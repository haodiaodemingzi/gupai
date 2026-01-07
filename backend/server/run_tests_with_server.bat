@echo off
chcp 65001 >nul
echo ==========================================
echo 启动测试服务器并运行测试
echo ==========================================

cd C:\Users\me\src\gupai\backend\server

echo.
echo 1. 在后台启动服务器...
start /B "" cargo run --bin doudizhu-server

echo.
echo 2. 等待服务器启动 (5秒)...
timeout /t 5 /nobreak

echo.
echo 3. 运行测试...
cargo test --test test_api

echo.
echo 4. 停止服务器...
taskkill /F /IM doudizhu-server.exe >nul 2>&1
taskkill /F /IM cargo.exe >nul 2>&1

echo.
echo ==========================================
echo 测试完成
echo ==========================================
pause
