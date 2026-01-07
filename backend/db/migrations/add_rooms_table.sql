-- 房间表迁移脚本
-- 执行: psql -d doudizhu -f add_rooms_table.sql

-- 房间表
CREATE TABLE IF NOT EXISTS rooms (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    room_code VARCHAR(6) UNIQUE NOT NULL,
    name VARCHAR(50) NOT NULL,
    host_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    config_id INT NOT NULL REFERENCES room_configs(id),
    status SMALLINT NOT NULL DEFAULT 0, -- 0:等待中, 1:游戏中, 2:已结束
    max_players INT NOT NULL DEFAULT 3,
    current_players INT NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 创建索引
CREATE INDEX idx_rooms_host_id ON rooms(host_id);
CREATE INDEX idx_rooms_config_id ON rooms(config_id);
CREATE INDEX idx_rooms_status ON rooms(status);
CREATE INDEX idx_rooms_created_at ON rooms(created_at);

-- 房间玩家表
CREATE TABLE IF NOT EXISTS room_players (
    id BIGSERIAL PRIMARY KEY,
    room_id UUID NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    seat_position INT NOT NULL, -- 座位位置 0,1,2
    is_landlord BOOLEAN DEFAULT FALSE,
    joined_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(room_id, user_id),
    UNIQUE(room_id, seat_position)
);

-- 创建索引
CREATE INDEX idx_room_players_room_id ON room_players(room_id);
CREATE INDEX idx_room_players_user_id ON room_players(user_id);

-- 房间操作日志表
CREATE TABLE IF NOT EXISTS room_logs (
    id BIGSERIAL PRIMARY KEY,
    room_id UUID NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
    user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    action VARCHAR(50) NOT NULL, -- create, join, leave, start, end
    metadata JSONB,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_room_logs_room_id ON room_logs(room_id);
CREATE INDEX idx_room_logs_created_at ON room_logs(created_at);

-- 添加 rooms 表的 room_code 唯一约束（如果还没有）
COMMENT ON COLUMN rooms.room_code IS '6位房间码，如 123456';
COMMENT ON COLUMN rooms.status IS '0=等待中, 1=游戏中, 2=已结束';
COMMENT ON COLUMN rooms.max_players IS '最大玩家数，斗地主默认3人';
