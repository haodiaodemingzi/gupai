#!/bin/bash

# 斗地主后端服务启动脚本

set -e

echo "🎮 斗地主后端服务启动脚本"
echo "================================"

# 检查Docker是否运行
if ! docker info > /dev/null 2>&1; then
    echo "❌ Docker未运行，请先启动Docker"
    exit 1
fi

echo "✅ Docker已运行"

# 启动PostgreSQL和Redis
echo ""
echo "📦 启动PostgreSQL和Redis..."
if ! docker ps | grep -q "my_postgres"; then
    docker compose up -d
    echo "✅ PostgreSQL和Redis已启动"
else
    echo "✅ PostgreSQL已经在运行"
fi

# 初始化数据库
echo ""
echo "📝 初始化数据库..."
bash scripts/init_db.sh

# 等待服务就绪
echo ""
echo "⏳ 等待服务就绪..."
sleep 3

# 构建所有模块
echo ""
echo "🔨 构建所有模块..."
cd backend
cargo build --workspace 2>&1 | grep -E "(Compiling|Finished|error)" || true
cd ..

echo ""
echo "🎉 服务启动完成！"
echo ""
echo "📋 服务列表："
echo "  📍 PostgreSQL: localhost:5432"
echo "  📍 Redis: localhost:6379"
echo ""
echo "🚀 下一步操作："
echo "  1. 启动鉴权服务:"
echo "     cd backend/crates/auth && cargo run"
echo ""
echo "  2. 启动WebSocket服务:"
echo "     cd backend/crates/websocket && cargo run"
echo ""
echo "  3. 查看环境配置:"
echo "     cat .env"
echo ""
echo "  4. 测试API:"
echo "     curl http://localhost:3000/api/v1/auth/sms-code -X POST -H 'Content-Type: application/json' -d '{\"phone\":\"13800138000\"}'"
echo ""
