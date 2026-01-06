//! 房间相关数据模型

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use sqlx::FromRow;
use uuid::Uuid;

#[derive(Debug, Clone, FromRow, Serialize, Deserialize)]
pub struct RoomConfig {
    pub id: i32,
    pub name: String,
    pub base_score: i32,
    pub min_entry_score: i64,
    pub max_multiplier: i32,
    pub timeout_seconds: i32,
    pub status: i16,
    pub created_at: DateTime<Utc>,
    pub updated_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct NewRoomConfig {
    pub name: String,
    pub base_score: i32,
    pub min_entry_score: i64,
    pub max_multiplier: i32,
    pub timeout_seconds: i32,
}

#[derive(Debug, Clone, FromRow, Serialize, Deserialize)]
pub struct GameLog {
    pub id: Uuid,
    pub room_config_id: i32,
    pub players: Vec<Uuid>,
    pub winner_type: i16,
    pub total_multiplier: i32,
    pub bottom_cards: Vec<i16>,
    pub seed: String,
    pub replay_data_url: Option<String>,
    pub created_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct NewGameLog {
    pub room_config_id: i32,
    pub players: Vec<Uuid>,
    pub winner_type: i16,
    pub total_multiplier: i32,
    pub bottom_cards: Vec<i16>,
    pub seed: String,
    pub replay_data_url: Option<String>,
}

impl RoomConfig {
    /// 检查配置是否激活
    pub fn is_active(&self) -> bool {
        self.status == 1
    }

    /// 检查玩家是否满足入场条件
    pub fn can_enter(&self, player_score: i64) -> bool {
        player_score >= self.min_entry_score
    }
}

impl GameLog {
    /// 检查地主是否获胜
    pub fn landlord_won(&self) -> bool {
        self.winner_type == 1
    }

    /// 检查农民是否获胜
    pub fn farmers_won(&self) -> bool {
        self.winner_type == 2
    }
}
