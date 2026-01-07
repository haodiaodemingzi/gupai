#!/bin/bash

# 测试登录API的脚本

API_URL="http://192.168.123.178:3000"

echo "=========================================="
echo "1. 测试健康检查接口"
echo "=========================================="
curl -s $API_URL/health | jq '.' || echo "检查jq是否安装"

echo ""
echo "=========================================="
echo "2. 测试登录接口 - 正确的用户名密码"
echo "=========================================="
curl -X POST $API_URL/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"testuser","password":"password123"}' | jq '.'

echo ""
echo "=========================================="
echo "3. 测试登录接口 - 错误的用户名"
echo "=========================================="
curl -X POST $API_URL/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"wronguser","password":"password123"}' | jq '.'

echo ""
echo "=========================================="
echo "4. 测试登录接口 - 错误的密码"
echo "=========================================="
curl -X POST $API_URL/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"testuser","password":"wrongpassword"}' | jq '.'
