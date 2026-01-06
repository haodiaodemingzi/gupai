//! 消息类型定义

use serde::{Deserialize, Serialize};
use uuid::Uuid;

/// WebSocket消息类型
#[derive(Debug, Serialize, Deserialize)]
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
    PlayCards {
        room_id: String,
        cards: Vec<String>,
    },
    PassTurn {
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
