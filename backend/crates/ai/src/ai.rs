//! AI决策模块

use crate::error::AIError;
use crate::strategy::{AIDifficulty, HandEvaluator, StrategyWeights};
use rand::Rng;
use serde::{Deserialize, Serialize};
use uuid::Uuid;

/// AI玩家
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AIPlayer {
    pub id: Uuid,
    pub nickname: String,
    pub difficulty: AIDifficulty,
    pub cards: Vec<String>,
}

impl AIPlayer {
    pub fn new(id: Uuid, nickname: String, difficulty: AIDifficulty) -> Self {
        Self {
            id,
            nickname,
            difficulty,
            cards: Vec::new(),
        }
    }

    /// 设置手牌
    pub fn set_cards(&mut self, cards: Vec<String>) {
        self.cards = cards;
    }

    /// 添加卡牌
    pub fn add_cards(&mut self, mut cards: Vec<String>) {
        self.cards.append(&mut cards);
    }

    /// 移除卡牌
    pub fn remove_cards(&mut self, cards: &[String]) -> Result<(), AIError> {
        for card in cards {
            let pos = self.cards.iter().position(|c| c == card);
            match pos {
                Some(idx) => {
                    self.cards.remove(idx);
                }
                None => {
                    return Err(AIError::Other(format!("手牌中没有{}", card)));
                }
            }
        }
        Ok(())
    }

    /// 获取手牌数量
    pub fn card_count(&self) -> usize {
        self.cards.len()
    }
}

/// AI托管服务
pub struct AIAutoPlayService {
    weights: StrategyWeights,
}

impl AIAutoPlayService {
    pub fn new(difficulty: AIDifficulty) -> Self {
        let weights = match difficulty {
            AIDifficulty::Easy => StrategyWeights::easy(),
            AIDifficulty::Medium => StrategyWeights::medium(),
            AIDifficulty::Hard => StrategyWeights::hard(),
        };

        Self { weights }
    }

    /// AI决策：出牌
    pub fn decide_play(
        &self,
        ai_player: &AIPlayer,
        last_played_cards: Option<&[String]>,
    ) -> Result<Vec<String>, AIError> {
        if ai_player.cards.is_empty() {
            return Err(AIError::EmptyHand);
        }

        // 如果是首出
        if last_played_cards.is_none() || last_played_cards.unwrap().is_empty() {
            return self.first_play(ai_player);
        }

        // 跟牌决策
        self.follow_play(ai_player, last_played_cards.unwrap())
    }

    /// 首出策略
    fn first_play(&self, ai_player: &AIPlayer) -> Result<Vec<String>, AIError> {
        let cards = &ai_player.cards;

        // 简单策略：出最小的单张
        if let Some(min_card) = cards.iter().min() {
            return Ok(vec![min_card.clone()]);
        }

        // 如果有小王或大王，优先出
        if let Some(joker) = cards.iter().find(|c| c.contains("王")) {
            return Ok(vec![joker.clone()]);
        }

        Err(AIError::NoValidPlay)
    }

    /// 跟牌策略
    fn follow_play(
        &self,
        ai_player: &AIPlayer,
        last_cards: &[String],
    ) -> Result<Vec<String>, AIError> {
        // 评估当前手牌强度
        let my_strength = HandEvaluator::evaluate_strength(&ai_player.cards);
        let last_strength = HandEvaluator::evaluate_strength(last_cards);

        // 根据策略权重决定是否过牌
        if HandEvaluator::should_pass(my_strength, last_strength, self.weights.pass_threshold) {
            // 过牌
            return Err(AIError::Other("过牌".to_string()));
        }

        // 尝试找到能管上的牌
        if last_cards.len() == 1 {
            // 单张
            if let Some(card) = self.find_bigger_single(ai_player, last_cards[0].clone()) {
                return Ok(vec![card]);
            }
        }

        // 没找到合适的牌，过牌
        Err(AIError::Other("过牌".to_string()))
    }

    /// 找到更大的单张
    fn find_bigger_single(&self, ai_player: &AIPlayer, card: String) -> Option<String> {
        ai_player.cards
            .iter()
            .filter(|c| self.is_card_greater(c, &card))
            .min_by_key(|c| c)
            .cloned()
    }

    /// 比较两张牌的大小
    fn is_card_greater(&self, card1: &str, card2: &str) -> bool {
        // 简化版本：只比较点数
        let rank1 = self.get_rank_value(card1);
        let rank2 = self.get_rank_value(card2);
        rank1 > rank2
    }

    /// 获取点数值
    fn get_rank_value(&self, card: &str) -> i32 {
        if card.contains("大王") {
            return 100;
        }
        if card.contains("小王") {
            return 99;
        }
        if card.ends_with("2") {
            return 15;
        }
        if card.ends_with("A") {
            return 14;
        }
        if card.ends_with("K") {
            return 13;
        }
        if card.ends_with("Q") {
            return 12;
        }
        if card.ends_with("J") {
            return 11;
        }
        if card.ends_with("10") {
            return 10;
        }

        // 提取数字
        card.chars()
            .last()
            .and_then(|c| c.to_digit(10))
            .map(|d| d as i32)
            .unwrap_or(0)
    }

    /// 更新策略权重
    pub fn update_weights(&mut self, weights: StrategyWeights) {
        self.weights = weights;
    }
}

/// AI决策结果
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AIDecision {
    pub action: AIAction,
    pub cards: Vec<String>,
    pub confidence: f32,
}

/// AI动作
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub enum AIAction {
    Play,   // 出牌
    Pass,   // 过牌
}
