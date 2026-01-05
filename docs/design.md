## 斗地主系统设计（Flutter 多端 + Rust 后端 + 管理后台）

- 客户端：Flutter 3+（H5/Android/iOS/桌面），WebSocket 长连，HTTP 获取配置；状态管理 **Riverpod**（已定）。
- 管理后台：React/Vue + Vite/Next.js，调用同一后端的后台接口。
- 后端：Rust + **axum**（tokio 异步，已定）；WS 网关 + 业务 API；可拆分服务：鉴权/账户、钱包与订单、匹配与房间/对局、AI 服务、配置与公告、后台管理。
- 数据：PostgreSQL/MySQL（主数据）、Redis（会话、匹配池、房间快照、限流）、对象存储或日志仓库（对局日志/复盘）。
- 通信：外部 HTTP/JSON + WebSocket；内部保持 HTTP/JSON（与外部一致，易排查、跨语言友好），gRPC/tonic 仅作后续扩展预留。
- 部署：Docker/K8s，Nginx 反代 + TLS，CDN 分发静态资源。

### 2. 模块职责
1) 网关与鉴权：JWT 颁发与刷新；WS 握手校验；限流；设备指纹与封禁。
2) 账户与钱包：用户信息、状态；钱包余额/冻结；流水与审计；幂等更新；手机号登录支持。
3) 订单与支付：无外部支付渠道，后台管理员可直接 CRUD 调整积分（类似欢乐豆）；如需正式充值，可后续增加渠道适配器。
4) 匹配与房间：匹配池分桶（按场次/段位）；房间状态机（准备/叫抢/出牌/结算）；计时与超时托管；房间分片/一致性 hash。
5) 对局逻辑：洗牌（Fisher–Yates，安全随机，种子存档）、发牌、叫/抢地主、出牌合法性校验、倍数与结算；保序广播；断线重连快照与历史操作补发。
6) AI 服务：规则+启发式策略（可扩 MCTS）；托管切换；服务端决策，客户端仅渲染。
7) 配置与公告：场次参数、开关、公告下发；灰度支持。
8) 管理后台接口：RBAC 权限校验；用户/订单/积分操作；场次与公告管理；对局日志查询；审计日志。
9) 观测与风控：结构化日志；指标（匹配/房间/支付成功率/掉线率）；限流、异常检测、设备指纹；告警。

### 3. 关键数据模型（概要）
- user(id, login_type, nickname, avatar, status, created_at, last_login, device_fp)
- wallet(user_id, balance, frozen, version)
- wallet_ledger(id, user_id, amount, type, order_id, room_id, created_at)
- order(order_id, user_id, channel, amount, currency, status, receipt, expired_at, callback_at)
- room(room_id, mode, players[3], landlord_seat, multipliers, bottom_cards, deck_seed, state, turn_index, timers, created_at, closed_at)
- match_queue(bucket, user_id, score/段位, enqueued_at)
- game_log(room_id, seed, operations(jsonl), result, version)
- config(key, value_json, updated_by)
- audit_log(actor, action, target, delta, created_at)

### 4. 协议与接口（摘要）
- HTTP：登录/刷新（含手机号登录）；获取配置/公告；后台 CRUD（用户、房间、配置、公告、积分调整、封禁）。
- WebSocket：match/join/leave/ready/call_landlord/play_cards/trustee_on/off/heartbeat；推送房间状态、计时、结果、聊天。
- 鉴权：HTTP Bearer；WS 连接需 token；重连用 token+room_id 拉取快照。

### 5. 关键流程（文字版）
- 洗牌与发牌：服务端 Fisher–Yates（安全随机），记录 deck_seed；发 17/20/3 底牌。
- 叫/抢地主：按顺序广播，超时则托管默认策略。
- 出牌与校验：牌型识别、比大小；非法指令拒绝并告警；倍数与炸弹/王炸规则。
- 结算：房间状态机进入结算；积分增减写入 wallet + ledger；房间关闭，日志落盘，事件通知客户端。
- 断线重连：凭 token+room_id 校验，推送房间快照与历史操作补发。
- 充值：创建订单→客户端调起渠道→回调验签→更新订单→入账→流水→事件推送。

### 6. AI 方案
- 初版：规则+启发式（出合法牌中选择收益/风险平衡）；
- 可扩展：MCTS 搜索有限深度；策略热更新；托管开关实时。

### 7. 安全与公平
- 全服务端裁决，防透视；TLS。
- 支付验签与幂等；频率限制、设备指纹、异常倍数检测。
- 房间日志+随机种子存档，便于仲裁与复盘。

### 8. 可观测性
- 日志：结构化（trace_id、room_id、user_id）。
- 指标：匹配耗时、房间存活、广播延迟、掉线率、支付成功率、错误率。
- 告警：关键失败率、支付回调异常、房间重放失败。

### 9. 部署与运维
- Docker 镜像，K8s 部署；按房间分片做无状态扩容。
- Nginx 反代 + TLS；CDN 分发静态资源。
- 迁移：使用 SQL 迁移工具（sqlx migrate/diesel 等）。

### 10. 风险与备选
- 客户端性能：Flutter Web 在低端机的性能与首屏体积，必要时裁剪资源或为 H5 适配轻量皮肤。
- 后端异步：选定框架后做压测，避免 WS 广播成为瓶颈；必要时拆 WS 网关与房间服务。
- 支付渠道：若 Stripe 不可用，需预留代充值/第三方聚合卡接口。
