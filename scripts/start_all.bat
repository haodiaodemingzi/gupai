@echo off
REM 一键启动所有服务

echo 🎮 一键启动所有斗地主后端服务
echo ==================================
echo.

REM 检查并启动Docker容器
echo [1/5] 检查PostgreSQL...
docker ps | findstr "my_postgres" >nul
if errorlevel 1 (
    echo 启动PostgreSQL...
    docker compose up -d
    timeout /t 5 /nobreak >nul
) else (
    echo PostgreSQL已运行
)

REM 初始化数据库
echo [2/5] 初始化数据库...
docker exec my_postgres psql -U myuser -d mydatabase -c "SELECT 1 FROM users LIMIT 1;" >nul 2>&1
if errorlevel 1 (
    echo 执行数据库初始化...
    docker exec -i my_postgres psql -U myuser -d mydatabase < db\init.sql
    timeout /t 2 /nobreak >nul
) else (
    echo 数据库已初始化
)

REM 构建项目
echo [3/5] 构建项目...
cd backend
cargo build --workspace 2>nul
cd ..

REM 启动鉴权服务
echo [4/5] 启动鉴权服务 (端口3000)...
start "鉴权服务" cmd /k "cd backend\crates\auth && cargo run"
timeout /t 3 /nobreak >nul

REM 启动WebSocket服务
echo [5/5] 启动WebSocket服务 (端口3001)...
start "WebSocket服务" cmd /k "cd backend\crates\websocket && cargo run"

echo.
echo ==================================
echo ✅ 所有服务已启动！
echo.
echo 📋 服务地址：
echo   📍 鉴权服务: http://localhost:3000
echo   📍 WebSocket: ws://localhost:3001
echo   📍 PostgreSQL: localhost:5432
echo   📍 Redis: localhost:6379
echo.
echo 💡 提示：
echo   - 各服务在独立窗口中运行
echo   - 关闭窗口即可停止对应服务
echo   - 按 Ctrl+C 可停止本脚本
echo.
pause
