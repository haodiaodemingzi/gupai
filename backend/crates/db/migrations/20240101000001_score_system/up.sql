-- 积分记录表
CREATE TABLE IF NOT EXISTS score_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL,
    room_id VARCHAR(255) NOT NULL,
    game_session_id UUID NOT NULL,
    score_change INTEGER NOT NULL,
    final_score INTEGER NOT NULL DEFAULT 0,
    multiplier INTEGER NOT NULL DEFAULT 1,
    bomb_count INTEGER NOT NULL DEFAULT 0,
    rocket_count INTEGER NOT NULL DEFAULT 0,
    is_winner BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 创建索引
CREATE INDEX IF NOT EXISTS idx_score_records_user_id ON score_records(user_id);
CREATE INDEX IF NOT EXISTS idx_score_records_room_id ON score_records(room_id);
CREATE INDEX IF NOT EXISTS idx_score_records_created_at ON score_records(created_at);

-- 房间规则表
CREATE TABLE IF NOT EXISTS room_rules (
    id VARCHAR(255) PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    base_score INTEGER NOT NULL DEFAULT 1,
    max_score INTEGER NOT NULL DEFAULT 100,
    bomb_multiplier INTEGER NOT NULL DEFAULT 2,
    rocket_multiplier INTEGER NOT NULL DEFAULT 2,
    landlord_bid_multiplier INTEGER NOT NULL DEFAULT 3,
    max_bombs INTEGER NOT NULL DEFAULT 10,
    allow_rocket BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 创建默认房间规则
INSERT INTO room_rules (id, name, base_score, max_score, bomb_multiplier, rocket_multiplier, landlord_bid_multiplier, max_bombs, allow_rocket)
VALUES ('default', '默认房间', 1, 100, 2, 2, 3, 10, true);

-- 游戏结算表
CREATE TABLE IF NOT EXISTS game_settlements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    room_id VARCHAR(255) NOT NULL,
    game_session_id UUID NOT NULL,
    winner_id UUID NOT NULL,
    winner_role VARCHAR(50) NOT NULL,
    base_score INTEGER NOT NULL,
    landlord_multiplier INTEGER NOT NULL,
    bomb_count INTEGER NOT NULL,
    rocket_count INTEGER NOT NULL,
    total_multiplier INTEGER NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 创建索引
CREATE INDEX IF NOT EXISTS idx_game_settlements_room_id ON game_settlements(room_id);
CREATE INDEX IF NOT EXISTS idx_game_settlements_game_session_id ON game_settlements(game_session_id);

-- 玩家结算详情表
CREATE TABLE IF NOT EXISTS player_settlement_details (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    settlement_id UUID NOT NULL REFERENCES game_settlements(id) ON DELETE CASCADE,
    player_id UUID NOT NULL,
    nickname VARCHAR(255) NOT NULL,
    role VARCHAR(50) NOT NULL,
    is_winner BOOLEAN NOT NULL,
    score_change INTEGER NOT NULL,
    final_score INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 创建索引
CREATE INDEX IF NOT EXISTS idx_player_settlement_details_settlement_id ON player_settlement_details(settlement_id);
CREATE INDEX IF NOT EXISTS idx_player_settlement_details_player_id ON player_settlement_details(player_id);
