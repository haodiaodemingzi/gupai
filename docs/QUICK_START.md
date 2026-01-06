# 🚀 快速启动指南

## 一键启动（推荐）

### Windows用户

双击运行或执行：
```bash
scripts\start_all.bat
```

这将自动：
1. ✅ 启动PostgreSQL和Redis（Docker）
2. ✅ 初始化数据库表结构
3. ✅ 构建所有Rust模块
4. ✅ 启动鉴权服务（端口3000）
5. ✅ 启动WebSocket服务（端口3001）

## 手动启动步骤

### 步骤1：启动数据库和Redis

```bash
# 使用Docker Compose启动
docker compose up -d

# 验证PostgreSQL是否启动
docker exec my_postgres pg_isready -U myuser -d mydatabase
```

### 步骤2：初始化数据库

**Windows:**
```bash
scripts\init_db.bat
```

**Linux/Mac:**
```bash
bash scripts/init_db.sh
```

或手动执行：
```bash
docker exec -i my_postgres psql -U myuser -d mydatabase < db/init.sql
```

### 步骤3：配置环境变量

已自动创建 `.env` 文件，配置如下：

```env
# 数据库
DATABASE_URL=postgresql://myuser:mypassword@localhost:5432/mydatabase

# Redis
REDIS_URL=redis://127.0.0.1:6379

# JWT密钥
JWT_SECRET=doudizhu-secret-key-change-in-production-2024

# 服务端口
AUTH_SERVER_PORT=3000
WEBSOCKET_SERVER_PORT=3001
```

### 步骤4：启动服务

#### 方式A：独立窗口启动（推荐开发时使用）

**启动鉴权服务：**
```bash
cd backend\crates\auth
cargo run
```

**启动WebSocket服务：**
```bash
cd backend\crates\websocket
cargo run
```

#### 方式B：后台启动（推荐生产环境）

使用 `start_all.bat` 脚本自动在后台启动所有服务。

## 服务地址

启动后可访问：

| 服务 | 地址 | 说明 |
|-----|------|-----|
| 鉴权API | http://localhost:3000 | JWT认证、短信验证 |
| WebSocket | ws://localhost:3001 | 实时游戏通信 |
| PostgreSQL | localhost:5432 | 数据库 |
| Redis | localhost:6379 | 缓存 |

## 测试服务

### 测试鉴权API

```bash
# 1. 发送短信验证码
curl http://localhost:3000/api/v1/auth/sms-code -X POST ^
  -H "Content-Type: application/json" ^
  -d "{\"phone\":\"13800138000\"}"

# 2. 手机号登录（使用验证码123456）
curl http://localhost:3000/api/v1/auth/login -X POST ^
  -H "Content-Type: application/json" ^
  -d "{\"phone\":\"13800138000\",\"code\":\"123456\",\"device_fp\":\"test123\"}"

# 3. 刷新Token
curl http://localhost:3000/api/v1/auth/refresh -X POST ^
  -H "Content-Type: application/json" ^
  -d "{\"refresh_token\":\"YOUR_REFRESH_TOKEN\"}"
```

### 测试WebSocket

使用WebSocket客户端连接：
```
ws://localhost:3001/ws/YOUR_USER_ID
```

发送消息：
```json
{
  "type": "Ping"
}
```

## 验证数据库

连接PostgreSQL查看表结构：

```bash
# 使用psql连接
docker exec -it my_postgres psql -U myuser -d mydatabase

# 查看所有表
\dt

# 查看用户数据
SELECT * FROM users;

# 查看房间配置
SELECT * FROM room_configs;

# 退出
\q
```

## 常见问题

### Q: PostgreSQL连接失败？
**A:** 检查Docker容器是否运行：
```bash
docker ps | grep my_postgres
```

### Q: 数据库表未创建？
**A:** 重新执行初始化脚本：
```bash
docker exec -i my_postgres psql -U myuser -d mydatabase < db/init.sql
```

### Q: 端口被占用？
**A:** 修改 `.env` 文件中的端口号，然后重启服务。

### Q: Redis连接失败？
**A:** 确保Redis在localhost:6379运行：
```bash
redis-cli ping
```

## 停止服务

### 停止应用服务
直接关闭各个服务的命令行窗口即可。

### 停止数据库和Redis
```bash
docker compose down
```

## 开发工具推荐

- **API测试**: Postman, Insomnia, curl
- **WebSocket测试**: WebSocket King, 在线工具
- **数据库管理**: DBeaver, pgAdmin 4
- **Redis管理**: RedisInsight

## 下一步

1. ✅ 数据库已初始化
2. ✅ 环境变量已配置
3. ✅ 服务已启动

现在可以：
- 开发游戏逻辑
- 集成AI托管
- 实现完整的游戏对局流程

查看各模块文档：
- [鉴权服务](../backend/crates/auth/README.md)
- [WebSocket服务](../backend/crates/websocket/README.md)
- [游戏逻辑](../backend/crates/game/README.md)
- [钱包系统](../backend/crates/wallet/README.md)
- [AI托管](../backend/crates/ai/README.md)
