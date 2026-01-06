@echo off
REM 斗地主后端服务启动脚本 (Windows)

echo 🎮 斗地主后端服务启动脚本
echo ================================

REM 检查Docker是否运行
docker info >nul 2>&1
if errorlevel 1 (
    echo ❌ Docker未运行，请先启动Docker
    pause
    exit /b 1
)

echo ✅ Docker已运行

REM 启动PostgreSQL和Redis
echo.
echo 📦 启动PostgreSQL和Redis...
docker ps | findstr "my_postgres" >nul
if errorlevel 1 (
    docker compose up -d
    echo ✅ PostgreSQL和Redis已启动
) else (
    echo ✅ PostgreSQL已经在运行
)

REM 初始化数据库
echo.
echo 📝 初始化数据库...
call scripts\init_db.bat

REM 等待服务就绪
echo.
echo ⏳ 等待服务就绪...
timeout /t 3 /nobreak >nul

REM 构建所有模块
echo.
echo 🔨 构建所有模块...
cd backend
cargo build --workspace
cd ..

echo.
echo 🎉 服务启动完成！
echo.
echo 📋 服务列表：
echo   📍 PostgreSQL: localhost:5432
echo   📍 Redis: localhost:6379
echo.
echo 🚀 下一步操作：
echo   1. 启动鉴权服务:
echo      cd backend\crates\auth ^&^& cargo run
echo.
echo   2. 启动WebSocket服务:
echo      cd backend\crates\websocket ^&^& cargo run
echo.
echo   3. 查看环境配置:
echo      type .env
echo.
echo   4. 测试API:
echo      curl http://localhost:3000/api/v1/auth/sms-code -X POST -H "Content-Type: application/json" -d "{\"phone\":\"13800138000\"}"
echo.

pause
