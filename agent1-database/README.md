# 斗地主游戏项目

## 技术栈
- **客户端**: Flutter (多端：H5/Android/iOS/桌面)，状态管理 Riverpod
- **后端**: Rust + axum，内部通信 HTTP/JSON
- **管理后台**: React/Vue + Vite
- **数据库**: PostgreSQL/MySQL + Redis

## 项目结构
```
gupai/
├── backend/          # Rust 后端
│   ├── gateway/      # API 网关 & WebSocket 服务
│   └── services/     # 业务服务（待添加）
├── client/           # Flutter 客户端（待初始化）
├── admin-web/        # 管理后台 Web（待初始化）
└── docs/            # 需求与设计文档
```

## 开发步骤
见 [docs/roadmap.md](docs/roadmap.md)

## 快速开始

### 后端开发
```bash
cd backend/gateway
cargo run
```

### 环境变量
复制 `.env.example` 到 `.env` 并配置相应值。

## 状态
- [x] M0: 准备
- [ ] M1: 骨架搭建
- [ ] M2: 核心玩法
- [ ] M3: AI 托管
- [ ] M4: 积分管理
- [ ] M5: 管理后台完善
- [ ] M6: 打磨与测试
- [ ] M7: 发布与运营
