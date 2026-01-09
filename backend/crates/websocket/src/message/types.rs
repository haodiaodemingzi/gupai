//! 消息类型定义

use serde::{Deserialize, Serialize};
use uuid::Uuid;

/// WebSocket消息类型
#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(tag = "type")]
pub enum Message {
    // 心跳
    Ping,
    Pong,

    // 用户相关
    JoinRoom {
        room_id: String,
    },
    LeaveRoom {
        room_id: String,
    },

    // 游戏相关
    StartGame {
        room_id: String,
    },
    LandlordCall {
        room_id: String,
    },
    PlayCards {
        room_id: String,
        cards: Vec<String>,
    },
    PassTurn {
        room_id: String,
    },

    // 洗牌请求 (后端洗牌)
    ShuffleRequest {
        room_id: String,
    },

    // 系统消息
    Error {
        code: i32,
        message: String,
    },
    System {
        message: String,
    },
}

/// 游戏相关响应消息
#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(tag = "type")]
pub enum GameMessage {
    // 洗牌完成
    ShuffleDone {
        room_id: String,
        shuffled: bool,
        seed: Option<String>,  // 可选的种子，用于验证
    },

    // 游戏开始
    GameStart {
        room_id: String,
        hand_cards: Vec<String>,
        bottom_cards: Vec<String>,
        landlord_id: Option<Uuid>,
    },

    // 出牌广播
    PlayCardsBroadcast {
        room_id: String,
        player_id: Uuid,
        cards: Vec<String>,
        card_type: String,
    },

    // 游戏结束/结算
    GameOver {
        room_id: String,
        winner_id: Uuid,
        winner_role: String,  // "Landlord" or "Peasant"
        scores: Vec<PlayerScoreResult>,
        bomb_count: u32,
        rocket_count: u32,
        total_multiplier: i32,
    },
}

/// 玩家结算结果
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PlayerScoreResult {
    pub player_id: Uuid,
    pub nickname: String,
    pub is_winner: bool,
    pub score_change: i32,
}

/// WebSocket响应
#[derive(Debug, Serialize, Deserialize)]
pub struct Response<T> {
    pub success: bool,
    pub data: Option<T>,
    pub error: Option<String>,
}

impl<T> Response<T> {
    pub fn success(data: T) -> Self {
        Self {
            success: true,
            data: Some(data),
            error: None,
        }
    }

    pub fn error(message: String) -> Self {
        Self {
            success: false,
            data: None,
            error: Some(message),
        }
    }
}

/// 连接状态
#[derive(Debug, Clone)]
pub struct Connection {
    pub user_id: String,
    pub room_id: Option<String>,
    pub is_alive: bool,
}

/// 房间信息
#[derive(Debug, Clone)]
pub struct Room {
    pub id: String,
    pub players: Vec<String>,
    pub game_state: Option<String>,
}
