//! 玩家定义

use crate::card::Card;
use serde::{Deserialize, Serialize};
use uuid::Uuid;

/// 玩家角色
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum PlayerRole {
    Landlord,  // 地主
    Peasant,   // 农民
}

/// 玩家状态
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum PlayerState {
    Waiting,    // 等待中
    Playing,    // 游戏中
    Passed,     // 已过牌
    Finished,   // 已出完牌
}

/// 玩家
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Player {
    pub id: Uuid,
    pub nickname: String,
    pub role: Option<PlayerRole>,
    pub state: PlayerState,
    pub cards: Vec<Card>,
}

impl Player {
    pub fn new(id: Uuid, nickname: String) -> Self {
        Self {
            id,
            nickname,
            role: None,
            state: PlayerState::Waiting,
            cards: Vec::new(),
        }
    }

    /// 添加手牌
    pub fn add_cards(&mut self, mut cards: Vec<Card>) {
        self.cards.append(&mut cards);
        self.sort_cards();
    }

    /// 移除手牌
    pub fn remove_cards(&mut self, cards: &[Card]) -> Result<(), String> {
        for card in cards {
            let pos = self.cards.iter().position(|c| c == card);
            match pos {
                Some(idx) => {
                    self.cards.remove(idx);
                }
                None => {
                    return Err(format!("手牌中没有{:?}", card));
                }
            }
        }
        Ok(())
    }

    /// 排序手牌 (从大到小)
    pub fn sort_cards(&mut self) {
        self.cards.sort_by(|a, b| b.rank.cmp(&a.rank));
    }

    /// 获取手牌数量
    pub fn card_count(&self) -> usize {
        self.cards.len()
    }

    /// 是否已出完牌
    pub fn is_finished(&self) -> bool {
        self.cards.is_empty()
    }

    /// 设置角色
    pub fn set_role(&mut self, role: PlayerRole) {
        self.role = Some(role);
        self.state = PlayerState::Playing;
    }

    /// 过牌
    pub fn pass(&mut self) {
        self.state = PlayerState::Passed;
    }
}
