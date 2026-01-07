@echo off
chcp 65001 >nul
echo ==========================================
echo 创建测试用户
echo ==========================================
echo.
echo 数据库连接信息：
echo   主机: localhost
echo   端口: 5432
echo   数据库: mydatabase
echo   用户名: myuser
echo.
echo 正在插入测试用户...
echo.
echo INSERT INTO users (phone, username, password_hash, nickname, avatar_url, status)
echo VALUES ('13800138000', 'testuser', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5NUyVV0Q1rPnK', '测试用户', 'https://api.dicebear.com/7.x/avataaars/svg?seed=testuser', 0);
echo.
echo ==========================================
echo 测试用户信息：
echo   用户名: testuser
echo   密码: password123
echo ==========================================
