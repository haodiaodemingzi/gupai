# 斗地主游戏后端

完整的斗地主游戏后端系统，采用Rust开发，模块化架构设计。

## ⚡ 快速启动

### Windows用户（推荐）

```bash
# 一键启动所有服务
scripts\start_all.bat
```

这将自动启动：
- ✅ PostgreSQL数据库（Docker）
- ✅ Redis缓存
- ✅ 鉴权服务（端口3000）
- ✅ WebSocket服务（端口3001）

### 详细启动指南

查看 [快速启动文档](docs/QUICK_START.md)

## 📦 模块架构

项目采用workspace架构，所有模块位于 `backend/crates/`：

| 模块 | 功能 | 状态 |
|-----|------|------|
| **auth** | JWT鉴权、短信验证 | ✅ 完成 |
| **websocket** | WebSocket实时通信 | ✅ 完成 |
| **game** | 游戏逻辑核心 | ✅ 完成 |
| **wallet** | 钱包系统 | ✅ 完成 |
| **ai** | AI决策托管 | ✅ 完成 |
| **common** | 公共模块 | ✅ 完成 |
| **db** | 数据库模块 | ✅ 完成 |
| **jwt** | JWT工具 | ✅ 完成 |

## 🎮 功能特性

### 核心功能
- ✅ 手机号登录
- ✅ 游客登录
- ✅ 实时游戏通信
- ✅ 完整的游戏逻辑
- ✅ 积分钱包管理
- ✅ AI托管系统

### 技术特点
- 🚀 高性能（Rust + tokio异步）
- 🔒 类型安全
- 📊 PostgreSQL持久化
- 💨 Redis缓存
- 🔐 JWT认证
- 🤖 AI决策引擎

## 📚 文档

- [快速启动](docs/QUICK_START.md) - 如何启动项目
- [模块整合指南](docs/INTEGRATION_GUIDE.md) - 7个Agent的模块整合说明
- [开发计划](docs/plans/) - 各Agent详细实施计划

### 各模块文档

- [鉴权服务](backend/crates/auth/README.md)
- [WebSocket服务](backend/crates/websocket/README.md)
- [游戏逻辑](backend/crates/game/README.md)
- [钱包系统](backend/crates/wallet/README.md)
- [AI托管](backend/crates/ai/README.md)

## 🗄️ 数据库

### PostgreSQL配置

- **数据库**: mydatabase
- **用户**: myuser
- **密码**: mypassword
- **端口**: 5432

### 表结构

- `users` - 用户表
- `wallets` - 钱包表
- `wallet_ledgers` - 钱包流水表
- `room_configs` - 房间配置表
- `game_logs` - 对局日志表
- `announcements` - 公告表
- `audit_logs` - 审计日志表

## 🔧 开发

### 环境要求

- Rust 1.70+
- Docker（用于PostgreSQL和Redis）
- PostgreSQL 14+
- Redis 6+

### 构建项目

```bash
cd backend
cargo build --workspace
```

### 运行测试

```bash
# 测试游戏逻辑
cd backend/crates/game
cargo test

# 测试数据库连接
cargo run --example test_db_connection
```

## 🚀 API示例

### 发送短信验证码

```bash
curl http://localhost:3000/api/v1/auth/sms-code \
  -X POST \
  -H "Content-Type: application/json" \
  -d '{"phone":"13800138000"}'
```

### 手机号登录

```bash
curl http://localhost:3000/api/v1/auth/login \
  -X POST \
  -H "Content-Type: application/json" \
  -d '{"phone":"13800138000","code":"123456","device_fp":"test"}'
```

### WebSocket连接

```
ws://localhost:3001/ws/YOUR_USER_ID
```

## 📂 项目结构

```
gupai/
├── backend/              # 后端代码
│   ├── crates/          # 所有模块
│   │   ├── auth/        # 鉴权服务 (Agent 3)
│   │   ├── websocket/   # WebSocket服务 (Agent 4)
│   │   ├── game/        # 游戏逻辑 (Agent 5)
│   │   ├── wallet/      # 钱包系统 (Agent 6)
│   │   ├── ai/          # AI托管 (Agent 7)
│   │   ├── common/      # 公共模块
│   │   ├── db/          # 数据库模块 (Agent 1)
│   │   ├── jwt/         # JWT工具
│   │   ├── protocol/    # 协议定义
│   │   └── redis/       # Redis工具
│   ├── gateway/         # API网关 (Agent 2)
│   └── services/        # 业务服务
├── src/                 # Agent 1的DAO层
├── db/                  # 数据库初始化脚本
├── scripts/             # 启动脚本
├── docs/                # 文档
└── compose.yml          # Docker Compose配置
```

## 🛠️ 常用命令

### 启动所有服务

```bash
# Windows
scripts\start_all.bat

# Linux/Mac
bash scripts/start_all.sh
```

### 初始化数据库

```bash
# Windows
scripts\init_db.bat

# Linux/Mac
bash scripts/init_db.sh
```

### 查看服务状态

```bash
# 查看Docker容器
docker ps

# 查看鉴权服务日志
curl http://localhost:3000/health

# 查看数据库
docker exec -it my_postgres psql -U myuser -d mydatabase
```

## 📝 License

MIT

## 👥 贡献

欢迎提交Issue和Pull Request！
