-- 斗地主数据库初始化脚本
-- PostgreSQL Schema

-- 启用UUID扩展
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 用户表
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    phone VARCHAR(20) UNIQUE NOT NULL,
    username VARCHAR(50) UNIQUE,
    password_hash VARCHAR(255),
    nickname VARCHAR(50) NOT NULL,
    avatar_url TEXT,
    status SMALLINT DEFAULT 0, -- 0:正常, 1:封禁
    device_fp TEXT,
    last_login_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 创建索引
CREATE INDEX idx_users_phone ON users(phone);
CREATE INDEX idx_users_username ON users(username);
CREATE INDEX idx_users_status ON users(status);

-- 钱包表
CREATE TABLE wallets (
    user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    balance BIGINT NOT NULL DEFAULT 0,
    frozen BIGINT NOT NULL DEFAULT 0,
    version INT NOT NULL DEFAULT 0, -- 乐观锁
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 钱包流水表
CREATE TABLE wallet_ledgers (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    amount BIGINT NOT NULL, -- 变动金额
    balance_after BIGINT NOT NULL, -- 变动后余额
    type VARCHAR(20) NOT NULL, -- RECHARGE, GAME_SETTLE, ADMIN_ADJUST
    order_id VARCHAR(64),
    room_id UUID,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 创建索引
CREATE INDEX idx_wallet_ledgers_user_id ON wallet_ledgers(user_id);
CREATE INDEX idx_wallet_ledgers_created_at ON wallet_ledgers(created_at);
CREATE INDEX idx_wallet_ledgers_room_id ON wallet_ledgers(room_id);

-- 房间配置表
CREATE TABLE room_configs (
    id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL,
    base_score INT NOT NULL,
    min_entry_score BIGINT NOT NULL,
    max_multiplier INT NOT NULL DEFAULT 16,
    timeout_seconds INT NOT NULL DEFAULT 30,
    status SMALLINT DEFAULT 1, -- 0:下线, 1:上线
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 对局日志表
CREATE TABLE game_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    room_config_id INT NOT NULL REFERENCES room_configs(id),
    players UUID[] NOT NULL, -- [地主, 农民1, 农民2]
    winner_type SMALLINT NOT NULL, -- 1:地主, 2:农民
    total_multiplier INT NOT NULL,
    bottom_cards SMALLINT[] NOT NULL,
    seed TEXT NOT NULL,
    replay_data_url TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 创建索引
CREATE INDEX idx_game_logs_room_config_id ON game_logs(room_config_id);
CREATE INDEX idx_game_logs_players ON game_logs USING GIN(players);
CREATE INDEX idx_game_logs_created_at ON game_logs(created_at);

-- 公告表
CREATE TABLE announcements (
    id SERIAL PRIMARY KEY,
    title VARCHAR(200) NOT NULL,
    content TEXT NOT NULL, -- Markdown格式
    priority INT DEFAULT 0,
    start_at TIMESTAMPTZ,
    end_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 审计日志表
CREATE TABLE audit_logs (
    id BIGSERIAL PRIMARY KEY,
    actor UUID NOT NULL, -- 操作人ID
    action VARCHAR(50) NOT NULL, -- 操作类型
    target UUID NOT NULL, -- 目标ID
    delta BIGINT NOT NULL, -- 变动值
    metadata JSONB, -- 额外信息
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_audit_logs_actor ON audit_logs(actor);
CREATE INDEX idx_audit_logs_target ON audit_logs(target);
CREATE INDEX idx_audit_logs_created_at ON audit_logs(created_at);

-- 插入默认房间配置
INSERT INTO room_configs (name, base_score, min_entry_score, max_multiplier, timeout_seconds)
VALUES
    ('初级场', 10, 1000, 16, 30),
    ('中级场', 50, 5000, 32, 25),
    ('高级场', 100, 20000, 64, 20);
