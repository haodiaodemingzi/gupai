# 斗地主后端模块整合说明

## 项目结构

所有7个Agent的代码已整合到项目中，采用模块化架构：

```
gupai/
├── backend/
│   ├── Cargo.toml              # Workspace配置
│   ├── crates/                 # 所有模块
│   │   ├── common/             # 公共模块
│   │   ├── db/                 # 数据库模块 (Agent 1的部分代码)
│   │   ├── jwt/                # JWT工具模块
│   │   ├── protocol/           # 协议定义
│   │   ├── redis/              # Redis工具
│   │   ├── auth/               # 鉴权服务 (Agent 3) ✨新增
│   │   ├── websocket/          # WebSocket服务 (Agent 4) ✨新增
│   │   ├── game/               # 游戏逻辑 (Agent 5) ✨新增
│   │   ├── wallet/             # 钱包系统 (Agent 6) ✨新增
│   │   └── ai/                 # AI决策 (Agent 7) ✨新增
│   ├── gateway/                # API网关
│   └── services/               # 业务服务
├── src/                        # Agent 1数据库代码（DAO层）
├── db/                         # Agent 1数据库Schema
└── docs/
    └── plans/                  # 各Agent详细计划
```

## 各模块功能说明

### ✨ 新增模块（来自7个Agent）

#### 1. backend/crates/auth/ (Agent 3 - 鉴权专家)
**功能**：JWT认证和短信验证码
- JWT Token管理（Access Token + Refresh Token）
- 短信验证码发送与验证
- 手机号登录
- 游客登录
- Token刷新

**使用方式**：
```rust
use doudizhu_auth::{JwtConfig, generate_tokens};

let config = JwtConfig::new("your-secret".to_string());
let tokens = generate_tokens(&config, user_id, &phone)?;
```

#### 2. backend/crates/websocket/ (Agent 4 - WebSocket工程师)
**功能**：实时通信
- WebSocket连接管理
- 消息路由与分发
- 房间管理
- 心跳保活

**连接地址**：`ws://localhost:3001/ws/{user_id}`

#### 3. backend/crates/game/ (Agent 5 - 游戏逻辑专家)
**功能**：核心游戏逻辑
- 54张牌定义
- 洗牌发牌算法
- 牌型识别
- 游戏状态管理

**使用方式**：
```rust
use doudizhu_game::{GameState, Player};

let mut game = GameState::new("room_123".to_string());
game.add_player(player1)?;
game.bid_landlord(player1_id)?;
game.play_cards(player1_id, cards)?;
```

#### 4. backend/crates/wallet/ (Agent 6 - 钱包系统工程师)
**功能**：积分管理
- 积分钱包
- 交易流水
- 并发控制（乐观锁）

**使用方式**：
```rust
use doudizhu_wallet::{Wallet, TransactionService};

let mut wallet = Wallet::new(user_id);
wallet.add_balance(1000)?;
```

#### 5. backend/crates/ai/ (Agent 7 - AI工程师)
**功能**：AI托管
- AI决策引擎
- 三种难度等级
- 牌力评估
- 自动托管

**使用方式**：
```rust
use doudizhu_ai::{AIPlayer, AIAutoPlayService, AIDifficulty};

let ai = AIPlayer::new(id, "AI".to_string(), AIDifficulty::Medium);
let service = AIAutoPlayService::new(AIDifficulty::Medium);
let cards = service.decide_play(&ai, last_cards)?;
```

### 原有模块

#### Agent 1 - 数据库架构师
**位置**：项目根目录的 `src/` 和 `db/`
- `src/dao/` - 数据访问层
- `src/models/` - 数据模型
- `db/init.sql` - PostgreSQL初始化脚本

#### Agent 2 - 基础设施工程师
**位置**：`backend/gateway/`
- API网关基础架构

## 如何使用

### 方式1：作为独立模块使用

每个模块都是独立的crate，可以单独使用：

```toml
# 在你的Cargo.toml中添加依赖
[dependencies]
doudizhu-auth = { path = "backend/crates/auth" }
doudizhu-game = { path = "backend/crates/game" }
doudizhu-wallet = { path = "backend/crates/wallet" }
doudizhu-ai = { path = "backend/crates/ai" }
```

### 方式2：运行各个模块

```bash
# 运行鉴权服务
cd backend/crates/auth
cargo run

# 运行WebSocket服务
cd backend/crates/websocket
cargo run

# 测试游戏逻辑
cd backend/crates/game
cargo test
```

### 方式3：查看各模块文档

每个模块都有详细的README：

```bash
cat backend/crates/auth/README.md
cat backend/crates/game/README.md
cat backend/crates/wallet/README.md
cat backend/crates/ai/README.md
```

## 编译整个项目

```bash
cd backend
cargo build --workspace
```

## 测试各个模块

```bash
# 测试游戏逻辑
cd backend/crates/game
cargo test

# 测试钱包系统
cd backend/crates/wallet
cargo test
```

## 注意事项

1. **依赖版本**：部分模块依赖特定的rustc版本（1.74+），如遇编译问题请更新rust工具链
2. **数据库初始化**：使用 `db/init.sql` 初始化PostgreSQL数据库
3. **环境变量**：部分模块需要配置环境变量（JWT密钥、Redis连接等）

## 下一步建议

1. **API集成**：在 `backend/gateway/` 中集成各个模块的服务
2. **数据库配置**：配置PostgreSQL连接
3. **Redis配置**：配置Redis用于缓存和会话管理
4. **启动服务**：依次启动鉴权、WebSocket等服务
5. **测试流程**：从注册登录到游戏对局的完整流程测试

## Git分支管理

所有Agent的代码都保存在独立的git分支中：

```bash
# 查看所有分支
git branch -a

# 合并某个分支到master
git checkout master
git merge agent3/auth
```

**建议**：当前代码已经整合，不需要合并这些分支。如需查看原始代码，可以切换到对应的分支查看。
