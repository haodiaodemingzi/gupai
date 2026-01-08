//! 错误定义

use thiserror::Error;

/// 游戏错误类型
#[derive(Error, Debug)]
pub enum GameError {
    #[error("牌型错误: {0}")]
    InvalidCardType(String),

    #[error("出牌不合法: {0}")]
    InvalidPlay(String),

    #[error("不是你的回合")]
    NotYourTurn,

    #[error("没有足够的牌")]
    NotEnoughCards,

    #[error("游戏已结束")]
    GameAlreadyEnded,

    #[error("游戏未开始")]
    GameNotStarted,

    #[error("玩家不存在: {0}")]
    PlayerNotFound(String),

    #[error("房间不存在: {0}")]
    RoomNotFound(String),

    #[error("房间已满")]
    RoomFull,

    #[error("玩家已经在游戏中")]
    AlreadyInGame,

    #[error("其他错误: {0}")]
    Other(String),
}

impl serde::Serialize for GameError {
    fn serialize<S>(&self, serializer: S) -> Result<S::Ok, S::Error>
    where
        S: serde::Serializer,
    {
        serializer.serialize_str(&self.to_string())
    }
}

impl From<String> for GameError {
    fn from(s: String) -> Self {
        GameError::Other(s)
    }
}
