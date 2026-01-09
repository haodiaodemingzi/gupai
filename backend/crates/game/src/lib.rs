//! 斗地主游戏逻辑库

pub mod card;
pub mod deck;
pub mod game;
pub mod player;
pub mod rule;
pub mod error;
pub mod settlement;
pub mod manager;
pub mod core;

// Re-export types from wallet module
pub use doudizhu_wallet::{ScoreRecord, RoomRules, ScoreService, RoomRulesService};

pub use card::*;
pub use deck::*;
pub use game::*;
pub use player::*;
pub use rule::*;
pub use error::*;
pub use settlement::*;
pub use manager::*;
pub use core::*;
