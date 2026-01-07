-- 创建测试用户
-- 密码: password123

INSERT INTO users (phone, username, password_hash, nickname, avatar_url, status)
VALUES (
    '13800138000',
    'testuser',
    '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5NUyVV0Q1rPnK',
    '测试用户',
    'https://api.dicebear.com/7.x/avataaars/svg?seed=testuser',
    0
);
