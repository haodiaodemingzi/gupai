//! AI策略模块

use serde::{Deserialize, Serialize};

/// AI难度等级
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum AIDifficulty {
    Easy,     // 简单
    Medium,   // 中等
    Hard,     // 困难
}

/// 策略权重
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct StrategyWeights {
    pub bomb_priority: f32,        // 炸弹优先级
    pub rocket_priority: f32,      // 火箭优先级
    pub pair_break_rate: f32,      // 拆对子概率
    pub triple_keep_rate: f32,     // 保留三张概率
    pub straight_priority: f32,    // 顺子优先级
    pub pass_threshold: f32,       // 过牌阈值
}

impl StrategyWeights {
    pub fn easy() -> Self {
        Self {
            bomb_priority: 0.5,
            rocket_priority: 0.5,
            pair_break_rate: 0.7,
            triple_keep_rate: 0.3,
            straight_priority: 0.3,
            pass_threshold: 0.3,
        }
    }

    pub fn medium() -> Self {
        Self {
            bomb_priority: 0.7,
            rocket_priority: 0.8,
            pair_break_rate: 0.5,
            triple_keep_rate: 0.5,
            straight_priority: 0.5,
            pass_threshold: 0.5,
        }
    }

    pub fn hard() -> Self {
        Self {
            bomb_priority: 0.9,
            rocket_priority: 0.95,
            pair_break_rate: 0.3,
            triple_keep_rate: 0.7,
            straight_priority: 0.7,
            pass_threshold: 0.7,
        }
    }
}

/// 牌力评估
pub struct HandEvaluator;

impl HandEvaluator {
    /// 评估手牌强度 (0-100)
    pub fn evaluate_strength(cards: &[String]) -> f32 {
        if cards.is_empty() {
            return 0.0;
        }

        // 简化的牌力计算
        let mut score = 0.0;

        // 炸弹加分
        let counts = Self::count_cards(cards);
        for &count in counts.values() {
            if count >= 4 {
                score += 20.0;
            }
        }

        // 大小王加分
        if cards.iter().any(|c| c.contains("大王")) {
            score += 15.0;
        }
        if cards.iter().any(|c| c.contains("小王")) {
            score += 12.0;
        }

        // 2和A加分
        let two_count = cards.iter().filter(|c| c.ends_with("2")).count();
        let a_count = cards.iter().filter(|c| c.ends_with("A")).count();
        score += (two_count * 3) as f32;
        score += (a_count * 2) as f32;

        // 手牌越少越强
        let card_count_bonus = (20 - cards.len()) as f32 * 2.0;
        score += card_count_bonus.max(0.0);

        score.min(100.0)
    }

    /// 统计各点数的牌数
    fn count_cards(cards: &[String]) -> std::collections::HashMap<String, usize> {
        let mut counts = std::collections::HashMap::new();
        for card in cards {
            // 提取点数（简化版）
            let rank = if card.contains("王") {
                card.clone()
            } else {
                card.chars().last().unwrap().to_string()
            };
            *counts.entry(rank).or_insert(0) += 1;
        }
        counts
    }

    /// 是否应该过牌
    pub fn should_pass(my_strength: f32, opponent_strength: f32, threshold: f32) -> bool {
        if my_strength < opponent_strength * threshold {
            return true;
        }
        false
    }
}
