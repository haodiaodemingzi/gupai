//! 结算模块
//!
//! 计算游戏得分：底分 × 倍数
//! 倍数来源：叫地主倍数、炸弹翻倍、火箭翻倍

use crate::card::Card;
use crate::player::{Player, PlayerRole};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

/// 结算信息
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Settlement {
    pub room_id: String,
    pub winner_id: Uuid,
    pub winner_role: PlayerRole,
    pub base_score: i32,
    pub landlord_multiplier: i32,    // 叫地主倍数 (1/2/3)
    pub bomb_count: u32,             // 炸弹数量
    pub rocket_count: u32,           // 火箭数量
    pub total_multiplier: i32,       // 总倍数
    pub scores: Vec<PlayerScore>,    // 各玩家得分
}

/// 单个玩家得分
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PlayerScore {
    pub player_id: Uuid,
    pub nickname: String,
    pub role: PlayerRole,
    pub is_winner: bool,
    pub score_change: i32,           // 分数变化（正为赢，负为输）
    pub final_score: i32,            // 结算后分数
}

/// 倍数来源详情
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MultiplierInfo {
    pub source: MultiplierSource,
    pub value: i32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub enum MultiplierSource {
    LandlordBid,   // 叫地主
    Bomb,          // 炸弹
    Rocket,        // 火箭
}

/// 结算器
pub struct SettlementCalculator {
    base_score: i32,
    landlord_multiplier: i32,
}

impl SettlementCalculator {
    /// 创建结算器
    pub fn new(base_score: i32, landlord_multiplier: i32) -> Self {
        Self {
            base_score,
            landlord_multiplier: landlord_multiplier.max(1),
        }
    }

    /// 计算总倍数
    /// 公式：叫地主倍数 × 2^炸弹数 × 2^火箭数
    pub fn calculate_total_multiplier(&self, bomb_count: u32, rocket_count: u32) -> i32 {
        let bomb_multiplier = 2_i32.pow(bomb_count);
        let rocket_multiplier = 2_i32.pow(rocket_count);
        self.landlord_multiplier * bomb_multiplier * rocket_multiplier
    }

    /// 计算整局结算
    pub fn calculate_settlement(
        &self,
        room_id: String,
        players: &[&Player],
        winner_id: Uuid,
        bomb_count: u32,
        rocket_count: u32,
    ) -> Settlement {
        let total_multiplier = self.calculate_total_multiplier(bomb_count, rocket_count);
        let winner = players.iter().find(|p| p.id == winner_id).unwrap();
        let winner_role = winner.role.unwrap();

        // 判断胜负：地主赢则农民都输，农民赢则地主输
        let landlord_wins = winner_role == PlayerRole::Landlord;

        // 计算每个玩家的得分变化
        let player_scores: Vec<_> = players.iter().map(|p| {
            let is_winner = p.id == winner_id;
            let role = p.role.unwrap();
            let is_landlord = role == PlayerRole::Landlord;

            let score_change = if is_winner {
                // 赢家得分 = 底分 × 总倍数 × 2 (赢两家)
                self.base_score * total_multiplier * 2
            } else if landlord_wins && is_landlord {
                // 地主赢：赢家得分已在上面计算，这里只处理输家
                0
            } else if !landlord_wins && !is_landlord {
                // 农民赢：同上
                0
            } else {
                // 输家扣分 = 底分 × 总倍数
                -(self.base_score * total_multiplier)
            };

            PlayerScore {
                player_id: p.id,
                nickname: p.nickname.clone(),
                role,
                is_winner,
                score_change,
                final_score: 0, // 实际分数由调用方根据当前分数计算
            }
        }).collect();

        // 计算输家的扣分总和，确保与赢家得分平衡
        let winner_gain: i32 = player_scores.iter()
            .filter(|p| p.is_winner)
            .map(|p| p.score_change)
            .sum();

        let loser_loss: i32 = player_scores.iter()
            .filter(|p| !p.is_winner)
            .map(|p| p.score_change)
            .sum();

        // 调整输家分数使总和为0
        let adjustment = -loser_loss - winner_gain;
        let scores: Vec<PlayerScore> = player_scores
            .into_iter()
            .map(|mut p| {
                if !p.is_winner {
                    // 输家平摊调整值
                    let adjustment_per_loser = adjustment / (players.len() - 1) as i32;
                    p.score_change += adjustment_per_loser;
                }
                p
            })
            .collect();

        // 计算最终分数（相对变化）
        Settlement {
            room_id,
            winner_id,
            winner_role,
            base_score: self.base_score,
            landlord_multiplier: self.landlord_multiplier,
            bomb_count,
            rocket_count,
            total_multiplier,
            scores,
        }
    }

    /// 统计手牌中的炸弹和火箭数量
    pub fn count_bombs_and_rockets(hand_cards: &[Card]) -> (u32, u32) {
        use std::collections::HashMap;
        use crate::card::Rank;

        let mut rank_count: HashMap<Rank, u32> = HashMap::new();
        for card in hand_cards {
            *rank_count.entry(card.rank).or_insert(0) += 1;
        }

        let bomb_count = rank_count.values().filter(|&&c| c == 4).count() as u32;
        let rocket_count = if rank_count.get(&Rank::SmallJoker) == Some(&1)
            && rank_count.get(&Rank::BigJoker) == Some(&1) {
            1
        } else {
            0
        };

        (bomb_count, rocket_count)
    }
}

/// 炸弹信息（用于前端展示）
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BombInfo {
    pub player_id: Uuid,
    pub card_indices: Vec<usize>,  // 炸弹牌的索引
    pub round: u32,                // 第几轮打出
}

/// 整局炸弹记录
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GameBombs {
    pub bombs: Vec<BombInfo>,
    pub total_bombs: u32,
    pub total_rockets: u32,
}

impl GameBombs {
    pub fn new() -> Self {
        Self {
            bombs: Vec::new(),
            total_bombs: 0,
            total_rockets: 0,
        }
    }

    /// 记录一次炸弹/火箭出牌
    pub fn record_bomb(&mut self, player_id: Uuid, card_indices: Vec<usize>, is_rocket: bool) {
        if is_rocket {
            self.total_rockets += 1;
        } else {
            self.total_bombs += 1;
        }

        self.bombs.push(BombInfo {
            player_id,
            card_indices,
            round: self.bombs.len() as u32 + 1,
        });
    }

    /// 获取当前总倍数因子
    pub fn get_multiplier_factor(&self) -> i32 {
        let bomb_factor = 2_i32.pow(self.total_bombs);
        let rocket_factor = 2_i32.pow(self.total_rockets);
        bomb_factor * rocket_factor
    }
}

impl Default for GameBombs {
    fn default() -> Self {
        Self::new()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::card::{Card, Suit, Rank};

    #[test]
    fn test_multiplier_calculation() {
        let calculator = SettlementCalculator::new(1, 2); // 底分1，叫地主3倍

        // 无炸弹无火箭
        assert_eq!(calculator.calculate_total_multiplier(0, 0), 2);

        // 1个炸弹
        assert_eq!(calculator.calculate_total_multiplier(1, 0), 4);

        // 2个炸弹
        assert_eq!(calculator.calculate_total_multiplier(2, 0), 8);

        // 1个火箭
        assert_eq!(calculator.calculate_total_multiplier(0, 1), 4);

        // 1炸弹 + 1火箭
        assert_eq!(calculator.calculate_total_multiplier(1, 1), 8);
    }

    #[test]
    fn test_settlement_calculation() {
        use crate::player::PlayerRole;

        let calculator = SettlementCalculator::new(10, 2); // 底分10，叫地主3倍

        let mut players = vec![
            Player::new(Uuid::new_v4(), "地主".to_string()),
            Player::new(Uuid::new_v4(), "农民1".to_string()),
            Player::new(Uuid::new_v4(), "农民2".to_string()),
        ];

        // 设置角色
        players[0].role = Some(PlayerRole::Landlord);
        players[1].role = Some(PlayerRole::Peasant);
        players[2].role = Some(PlayerRole::Peasant);

        // 地主赢，2个炸弹
        let player_refs: Vec<_> = players.iter().collect();
        let settlement = calculator.calculate_settlement(
            "room1".to_string(),
            &player_refs,
            players[0].id,
            2,
            0,
        );

        assert_eq!(settlement.total_multiplier, 8); // 2 * 2^2 = 8
        assert_eq!(settlement.bomb_count, 2);

        // 赢家得分：10 * 8 * 2 = 160
        let winner_score = settlement.scores.iter()
            .find(|p| p.is_winner)
            .unwrap();
        assert_eq!(winner_score.score_change, 160);

        // 每个输家扣分：-80
        let loser_scores: Vec<_> = settlement.scores.iter()
            .filter(|p| !p.is_winner)
            .collect();
        assert_eq!(loser_scores.len(), 2);
        for loser in loser_scores {
            assert_eq!(loser.score_change, -80);
        }
    }

    #[test]
    fn test_count_bombs_and_rockets() {
        // 测试炸弹
        let hand1 = vec![
            Card::new(Suit::Spade, Rank::Four),
            Card::new(Suit::Heart, Rank::Four),
            Card::new(Suit::Diamond, Rank::Four),
            Card::new(Suit::Club, Rank::Four),
        ];
        let (bomb, rocket) = SettlementCalculator::count_bombs_and_rockets(&hand1);
        assert_eq!(bomb, 1);
        assert_eq!(rocket, 0);

        // 测试火箭
        let hand2 = vec![
            Card::new(Suit::Joker, Rank::SmallJoker),
            Card::new(Suit::Joker, Rank::BigJoker),
        ];
        let (bomb, rocket) = SettlementCalculator::count_bombs_and_rockets(&hand2);
        assert_eq!(bomb, 0);
        assert_eq!(rocket, 1);

        // 测试普通手牌
        let hand3 = vec![
            Card::new(Suit::Spade, Rank::Three),
            Card::new(Suit::Heart, Rank::Five),
            Card::new(Suit::Diamond, Rank::Seven),
        ];
        let (bomb, rocket) = SettlementCalculator::count_bombs_and_rockets(&hand3);
        assert_eq!(bomb, 0);
        assert_eq!(rocket, 0);
    }
}
