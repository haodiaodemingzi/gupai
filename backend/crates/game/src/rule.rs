//! 游戏规则

use crate::card::{Card, CardType, Rank};
use crate::error::GameError;
use std::collections::HashMap;
use serde::{Serialize, Deserialize};

/// 牌型分析结果
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CardAnalysis {
    pub card_type: CardType,
    pub main_rank: Rank,
    pub length: usize,
}

/// 游戏规则
pub struct GameRules;

impl GameRules {
    /// 分析牌型
    pub fn analyze_cards(cards: &[Card]) -> Result<CardAnalysis, GameError> {
        if cards.is_empty() {
            return Err(GameError::InvalidCardType("空牌".to_string()));
        }

        // 统计每个点数的牌数
        let mut rank_count: HashMap<Rank, usize> = HashMap::new();
        for card in cards {
            *rank_count.entry(card.rank).or_insert(0) += 1;
        }

        let sorted_ranks: Vec<_> = rank_count.keys().collect();
        let counts: Vec<_> = rank_count.values().cloned().collect();

        match cards.len() {
            1 => Ok(CardAnalysis {
                card_type: CardType::Single,
                main_rank: cards[0].rank,
                length: 1,
            }),
            2 => {
                // 对子或火箭
                if sorted_ranks.len() == 1 {
                    Ok(CardAnalysis {
                        card_type: CardType::Pair,
                        main_rank: cards[0].rank,
                        length: 1,
                    })
                } else if sorted_ranks.iter().any(|&r| *r == Rank::SmallJoker)
                        && sorted_ranks.iter().any(|&r| *r == Rank::BigJoker) {
                    Ok(CardAnalysis {
                        card_type: CardType::Rocket,
                        main_rank: Rank::BigJoker,
                        length: 1,
                    })
                } else {
                    Err(GameError::InvalidCardType("无效的对子".to_string()))
                }
            }
            3 => {
                // 三张
                if sorted_ranks.len() == 1 {
                    Ok(CardAnalysis {
                        card_type: CardType::Triple,
                        main_rank: cards[0].rank,
                        length: 1,
                    })
                } else {
                    Err(GameError::InvalidCardType("无效的三张".to_string()))
                }
            }
            4 => {
                // 三带一、炸弹
                if counts.contains(&4) {
                    Ok(CardAnalysis {
                        card_type: CardType::Bomb,
                        main_rank: **sorted_ranks.iter().find(|&&r| rank_count[&r] == 4).unwrap(),
                        length: 1,
                    })
                } else if counts.contains(&3) && counts.contains(&1) {
                    let main_rank = **sorted_ranks.iter().find(|&&r| rank_count[&r] == 3).unwrap();
                    Ok(CardAnalysis {
                        card_type: CardType::TripleWithSingle,
                        main_rank,
                        length: 1,
                    })
                } else {
                    Err(GameError::InvalidCardType("无效的4张牌组合".to_string()))
                }
            }
            5 => {
                // 三带二、顺子
                if counts.contains(&3) && counts.contains(&2) {
                    let main_rank = **sorted_ranks.iter().find(|&&r| rank_count[&r] == 3).unwrap();
                    Ok(CardAnalysis {
                        card_type: CardType::TripleWithPair,
                        main_rank,
                        length: 1,
                    })
                } else if Self::is_straight(&sorted_ranks) {
                    let min_rank = sorted_ranks.iter().min().unwrap();
                    Ok(CardAnalysis {
                        card_type: CardType::Straight,
                        main_rank: **min_rank,
                        length: 5,
                    })
                } else {
                    Err(GameError::InvalidCardType("无效的5张牌组合".to_string()))
                }
            }
            6 => {
                // 四带二、顺子、连对(3对)、飞机
                if counts.contains(&4) && counts.iter().filter(|&&c| c == 1).count() == 2 {
                    let main_rank = **sorted_ranks.iter().find(|&&r| rank_count[&r] == 4).unwrap();
                    Ok(CardAnalysis {
                        card_type: CardType::FourWithTwo,
                        main_rank,
                        length: 1,
                    })
                } else if counts.contains(&4) && counts.contains(&2) {
                    let main_rank = **sorted_ranks.iter().find(|&&r| rank_count[&r] == 4).unwrap();
                    Ok(CardAnalysis {
                        card_type: CardType::FourWithTwoPairs,
                        main_rank,
                        length: 1,
                    })
                } else if Self::is_consecutive_pairs(&sorted_ranks, &rank_count) {
                    let min_rank = sorted_ranks.iter().min().unwrap();
                    Ok(CardAnalysis {
                        card_type: CardType::ConsecutivePairs,
                        main_rank: **min_rank,
                        length: 3,
                    })
                } else if Self::is_airplane_with_single(&sorted_ranks, &rank_count, cards.len()) {
                    let main_rank = Self::get_airplane_main_rank(&sorted_ranks, &rank_count);
                    Ok(CardAnalysis {
                        card_type: CardType::AirplaneWithSingle,
                        main_rank,
                        length: 2,
                    })
                } else if Self::is_straight(&sorted_ranks) {
                    let min_rank = sorted_ranks.iter().min().unwrap();
                    Ok(CardAnalysis {
                        card_type: CardType::Straight,
                        main_rank: **min_rank,
                        length: 6,
                    })
                } else if Self::is_airplane_with_single(&sorted_ranks, &rank_count, cards.len()) {
                    let main_rank = Self::get_airplane_main_rank(&sorted_ranks, &rank_count);
                    Ok(CardAnalysis {
                        card_type: CardType::AirplaneWithSingle,
                        main_rank,
                        length: sorted_ranks.len() / 2,
                    })
                } else if Self::is_airplane(&sorted_ranks, &rank_count) {
                    let main_rank = Self::get_airplane_main_rank(&sorted_ranks, &rank_count);
                    Ok(CardAnalysis {
                        card_type: CardType::Airplane,
                        main_rank,
                        length: sorted_ranks.len(),
                    })
                } else {
                    Err(GameError::InvalidCardType("无效的6张牌组合".to_string()))
                }
            }
            _ => {
                // 更复杂的牌型分析
                if Self::is_straight(&sorted_ranks) {
                    let min_rank = sorted_ranks.iter().min().unwrap();
                    Ok(CardAnalysis {
                        card_type: CardType::Straight,
                        main_rank: **min_rank,
                        length: cards.len(),
                    })
                } else if Self::is_consecutive_pairs(&sorted_ranks, &rank_count) {
                    let min_rank = sorted_ranks.iter().min().unwrap();
                    Ok(CardAnalysis {
                        card_type: CardType::ConsecutivePairs,
                        main_rank: **min_rank,
                        length: cards.len() / 2,
                    })
                } else if Self::is_airplane_with_pair(&sorted_ranks, &rank_count, cards.len()) {
                    let main_rank = Self::get_airplane_main_rank(&sorted_ranks, &rank_count);
                    Ok(CardAnalysis {
                        card_type: CardType::AirplaneWithPair,
                        main_rank,
                        length: cards.len() / 5,
                    })
                } else if Self::is_airplane_with_single(&sorted_ranks, &rank_count, cards.len()) {
                    let main_rank = Self::get_airplane_main_rank(&sorted_ranks, &rank_count);
                    Ok(CardAnalysis {
                        card_type: CardType::AirplaneWithSingle,
                        main_rank,
                        length: cards.len() / 4,
                    })
                } else if Self::is_airplane(&sorted_ranks, &rank_count) {
                    let main_rank = Self::get_airplane_main_rank(&sorted_ranks, &rank_count);
                    Ok(CardAnalysis {
                        card_type: CardType::Airplane,
                        main_rank,
                        length: cards.len() / 3,
                    })
                } else {
                    Err(GameError::InvalidCardType("未识别的牌型".to_string()))
                }
            }
        }
    }

    /// 检查是否是顺子
    fn is_straight(ranks: &[&Rank]) -> bool {
        if ranks.len() < 5 {
            return false;
        }

        // 顺子不能包含2和王
        for r in ranks {
            if **r == Rank::Two || **r == Rank::SmallJoker || **r == Rank::BigJoker {
                return false;
            }
        }

        // 检查连续性 - 简化版本
        let valid_ranks = [
            Rank::Three, Rank::Four, Rank::Five, Rank::Six, Rank::Seven,
            Rank::Eight, Rank::Nine, Rank::Ten, Rank::Jack, Rank::Queen, Rank::King, Rank::Ace,
        ];

        for i in 0..ranks.len() {
            let rank_ref = ranks[i];
            let pos = valid_ranks.iter().position(|r| *r == *rank_ref);
            if pos.is_none() {
                return false;
            }
            if i > 0 {
                let prev_rank_ref = ranks[i-1];
                let prev_pos = valid_ranks.iter().position(|r| *r == *prev_rank_ref).unwrap();
                if pos != Some(prev_pos + 1) {
                    return false;
                }
            }
        }

        true
    }

    /// 检查是否是连对
    fn is_consecutive_pairs(ranks: &[&Rank], count: &HashMap<Rank, usize>) -> bool {
        if ranks.len() < 3 {
            return false;
        }

        // 所有牌必须是成对的
        for r in ranks {
            if count[r] != 2 {
                return false;
            }
        }

        // 检查连续性
        Self::are_ranks_consecutive(ranks)
    }

    /// 检查是否是飞机（纯飞机，不带附加牌）
    fn is_airplane(ranks: &[&Rank], count: &HashMap<Rank, usize>) -> bool {
        if ranks.len() < 2 {
            return false;
        }

        // 检查是否有连续的3张或以上
        for r in ranks {
            if count[r] != 3 {
                return false;
            }
        }

        // 检查连续性
        Self::are_ranks_consecutive(ranks)
    }

    /// 检查是否是飞机带单（飞机 + 若干单牌）
    fn is_airplane_with_single(ranks: &[&Rank], count: &HashMap<Rank, usize>, total_cards: usize) -> bool {
        let triple_count = ranks.iter().filter(|r| count[r] == 3).count();
        let single_count = ranks.iter().filter(|r| count[r] == 1).count();

        // 飞机带单：需要连续的三张 + 相同数量的单牌
        if triple_count < 2 {
            return false;
        }

        // 检查三张是否连续
        let triple_ranks: Vec<&Rank> = ranks.iter().copied().filter(|r| count[*r] == 3).collect();
        if !Self::are_ranks_consecutive(&triple_ranks) {
            return false;
        }

        // 单牌数量等于三张的数量
        single_count == triple_count && total_cards == triple_count + single_count
    }

    /// 检查是否是飞机带对（飞机 + 若干对子）
    fn is_airplane_with_pair(ranks: &[&Rank], count: &HashMap<Rank, usize>, total_cards: usize) -> bool {
        let triple_count = ranks.iter().filter(|r| count[r] == 3).count();
        let pair_count = ranks.iter().filter(|r| count[r] == 2).count();

        // 飞机带对：需要连续的三张 + 相同数量的对子
        if triple_count < 2 {
            return false;
        }

        // 检查三张是否连续
        let triple_ranks: Vec<&Rank> = ranks.iter().copied().filter(|r| count[*r] == 3).collect();
        if !Self::are_ranks_consecutive(&triple_ranks) {
            return false;
        }

        // 对子数量等于三张的数量
        pair_count == triple_count && total_cards == triple_count * 3 + pair_count * 2
    }

    /// 检查牌点是否连续
    fn are_ranks_consecutive(ranks: &[&Rank]) -> bool {
        if ranks.len() < 2 {
            return false;
        }

        // 排除2和王
        for r in ranks {
            if **r == Rank::Two || **r == Rank::SmallJoker || **r == Rank::BigJoker {
                return false;
            }
        }

        let valid_ranks = [
            Rank::Three, Rank::Four, Rank::Five, Rank::Six, Rank::Seven,
            Rank::Eight, Rank::Nine, Rank::Ten, Rank::Jack, Rank::Queen, Rank::King, Rank::Ace,
        ];

        // 获取每个牌在valid_ranks中的位置
        let positions: Vec<usize> = ranks.iter()
            .filter_map(|r| valid_ranks.iter().position(|vr| vr == *r))
            .collect();

        if positions.len() != ranks.len() {
            return false;
        }

        // 检查位置是否连续
        for i in 1..positions.len() {
            if positions[i] != positions[i-1] + 1 {
                return false;
            }
        }

        true
    }

    /// 获取飞机的主牌点数
    fn get_airplane_main_rank(ranks: &[&Rank], count: &HashMap<Rank, usize>) -> Rank {
        // 返回连续三张中的最小值
        ranks.iter().min().map_or(Rank::Three, |v| **v)
    }

    /// 比较牌型大小
    pub fn can_beat(
        current: &CardAnalysis,
        last: &CardAnalysis,
        cards_count: usize,
    ) -> bool {
        // 火箭最大
        if current.card_type == CardType::Rocket {
            return true;
        }
        if last.card_type == CardType::Rocket {
            return false;
        }

        // 炸弹比普通牌大
        if current.card_type == CardType::Bomb && last.card_type != CardType::Bomb {
            return true;
        }
        if last.card_type == CardType::Bomb && current.card_type != CardType::Bomb {
            return false;
        }

        // 相同牌型比较
        if current.card_type == last.card_type && current.length == last.length {
            current.main_rank > last.main_rank
        } else {
            false
        }
    }
}
