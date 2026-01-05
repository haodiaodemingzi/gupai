# 数据库 Schema 设计 (PostgreSQL)

## 1. 用户表 (users)
存储用户的基本信息和登录状态。

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| id | UUID | 主键，默认 `gen_random_uuid()` |
| phone | VARCHAR(20) | 手机号，唯一索引 |
| nickname | VARCHAR(50) | 昵称 |
| avatar_url | TEXT | 头像地址 |
| status | SMALLINT | 状态: 0-正常, 1-封禁 |
| last_login_at | TIMESTAMPTZ | 最后登录时间 |
| created_at | TIMESTAMPTZ | 注册时间 |
| updated_at | TIMESTAMPTZ | 更新时间 |

## 2. 钱包表 (wallets)
存储用户的积分资产。

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| user_id | UUID | 外键，关联 `users.id`，唯一索引 |
| balance | BIGINT | 余额（积分），默认 0 |
| frozen | BIGINT | 冻结金额，默认 0 |
| version | INT | 乐观锁版本号 |
| updated_at | TIMESTAMPTZ | 最后更新时间 |

## 3. 钱包流水表 (wallet_ledgers)
记录积分变动细节。

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| id | BIGSERIAL | 主键 |
| user_id | UUID | 外键，关联 `users.id` |
| amount | BIGINT | 变动金额（正负） |
| balance_after | BIGINT | 变动后余额 |
| type | VARCHAR(20) | 类型: `RECHARGE` (充值), `GAME_SETTLE` (对局结算), `ADMIN_ADJUST` (调账) |
| order_id | VARCHAR(64) | 关联订单或房间 ID |
| created_at | TIMESTAMPTZ | 发生时间 |

## 4. 房间配置表 (room_configs)
存储不同场次的规则配置。

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| id | SERIAL | 主键 |
| name | VARCHAR(50) | 场次名称: 如“初级场”, “精英场” |
| base_score | INT | 底分 |
| min_entry_score | BIGINT | 入场最低积分要求 |
| max_multiplier | INT | 倍数上限 |
| timeout_seconds | INT | 出牌超时时间（秒） |
| status | SMALLINT | 状态: 0-下线, 1-上线 |

## 5. 对局记录表 (game_logs)
存储已完成的牌局概要。

| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| id | UUID | 主键 |
| room_config_id | INT | 关联场次配置 |
| players | UUID[] | 玩家 ID 数组 [地主, 农民1, 农民2] |
| winner_type | SMALLINT | 胜者: 1-地主, 2-农民 |
| total_multiplier | INT | 最终总倍数 |
| bottom_cards | SMALLINT[] | 底牌 |
| seed | TEXT | 洗牌随机种子 |
| replay_data_url | TEXT | 对局回放数据 (存储在对象存储中的 JSONL 地址) |
| created_at | TIMESTAMPTZ | 结束时间 |

## 6. 公告表 (announcements)
| 字段名 | 类型 | 说明 |
| --- | --- | --- |
| id | SERIAL | 主键 |
| title | VARCHAR(200) | 标题 |
| content | TEXT | 内容 (Markdown) |
| priority | INT | 优先级 |
| start_at | TIMESTAMPTZ | 展示开始时间 |
| end_at | TIMESTAMPTZ | 展示结束时间 |
| created_at | TIMESTAMPTZ | 创建时间 |
