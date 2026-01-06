@echo off
echo 🎮 启动斗地主后端服务
echo ================================
echo.
echo 正在启动整合后的后端服务...
echo.
echo 服务包括：
echo   📍 HTTP API: http://localhost:3000
echo   📍 WebSocket: ws://localhost:3001
echo.
cd backend\server
cargo run
