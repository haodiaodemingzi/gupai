@echo off
REM 斗地主数据库初始化脚本 (Windows)

echo 🚀 开始初始化斗地主数据库...

REM 等待PostgreSQL启动
echo ⏳ 等待PostgreSQL启动...
:waitloop
docker exec my_postgres pg_isready -U myuser -d mydatabase >nul 2>&1
if errorlevel 1 (
    echo   PostgreSQL还未就绪，等待中...
    timeout /t 2 /nobreak >nul
    goto waitloop
)

echo ✅ PostgreSQL已就绪

REM 执行初始化SQL
echo 📝 执行数据库初始化脚本...
docker exec -i my_postgres psql -U myuser -d mydatabase < db\init.sql

echo.
echo ✅ 数据库初始化完成！
echo.
echo 📊 数据库信息：
echo   - 主机: localhost:5432
echo   - 数据库: mydatabase
echo   - 用户: myuser
echo.
echo 📋 已创建的表：
echo   - users (用户表)
echo   - wallets (钱包表)
echo   - wallet_ledgers (钱包流水表)
echo   - room_configs (房间配置表)
echo   - game_logs (对局日志表)
echo   - announcements (公告表)
echo   - audit_logs (审计日志表)
echo.
echo 🎮 初始房间配置：
echo   - 初级场: 底分10, 入场1000
echo   - 中级场: 底分50, 入场5000
echo   - 高级场: 底分100, 入场20000
echo.

pause
