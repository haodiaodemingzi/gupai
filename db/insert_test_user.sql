-- 插入测试用户
-- 注意：密码是 "password123" 的 bcrypt hash

INSERT INTO users (phone, username, password_hash, nickname, avatar_url, status)
VALUES
    ('13800138000', 'testuser', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5NUyVV0Q1rPnK', '测试用户', 'https://api.dicebear.com/7.x/avataaars/svg?seed=testuser', 0)
ON CONFLICT (username) DO NOTHING;
