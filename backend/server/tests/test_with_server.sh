#!/bin/bash

echo "启动测试服务器..."

# 在后台启动服务器
cd C:/Users/me/src/gupai/backend/server
cargo run --bin doudizhu-server &
SERVER_PID=$!

# 等待服务器启动
echo "等待服务器启动..."
sleep 5

# 运行测试
echo "运行测试..."
cargo test --test test_api

# 停止服务器
echo "停止服务器..."
kill $SERVER_PID

echo "测试完成"
