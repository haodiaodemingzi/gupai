//! 卡牌定义

use serde::{Deserialize, Serialize};
use std::fmt;

/// 卡牌花色
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord, Serialize, Deserialize)]
pub enum Suit {
    Club,    // 梅花
    Diamond, // 方片
    Heart,   // 红桃
    Spade,   // 黑桃
    Joker,   // 大小王
}

impl fmt::Display for Suit {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Suit::Spade => write!(f, "♠"),
            Suit::Heart => write!(f, "♥"),
            Suit::Diamond => write!(f, "♦"),
            Suit::Club => write!(f, "♣"),
            Suit::Joker => write!(f, "JOKER"),
        }
    }
}

/// 卡牌点数 (3-10, J, Q, K, A, 2, 小王, 大王)
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize, Deserialize)]
pub enum Rank {
    Three = 3,
    Four = 4,
    Five = 5,
    Six = 6,
    Seven = 7,
    Eight = 8,
    Nine = 9,
    Ten = 10,
    Jack = 11,
    Queen = 12,
    King = 13,
    Ace = 14,
    Two = 15,
    SmallJoker = 16,
    BigJoker = 17,
}

impl fmt::Display for Rank {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Rank::Three => write!(f, "3"),
            Rank::Four => write!(f, "4"),
            Rank::Five => write!(f, "5"),
            Rank::Six => write!(f, "6"),
            Rank::Seven => write!(f, "7"),
            Rank::Eight => write!(f, "8"),
            Rank::Nine => write!(f, "9"),
            Rank::Ten => write!(f, "10"),
            Rank::Jack => write!(f, "J"),
            Rank::Queen => write!(f, "Q"),
            Rank::King => write!(f, "K"),
            Rank::Ace => write!(f, "A"),
            Rank::Two => write!(f, "2"),
            Rank::SmallJoker => write!(f, "小王"),
            Rank::BigJoker => write!(f, "大王"),
        }
    }
}

/// 卡牌
#[derive(Debug, Clone, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub struct Card {
    pub suit: Suit,
    pub rank: Rank,
}

impl Card {
    pub fn new(suit: Suit, rank: Rank) -> Self {
        Self { suit, rank }
    }

    /// 比较两张牌的大小
    pub fn compare(&self, other: &Card) -> std::cmp::Ordering {
        // 先比较点数
        match self.rank.cmp(&other.rank) {
            std::cmp::Ordering::Equal => {
                // 点数相同则比较花色（仅用于非JOKER牌）
                if self.suit == Suit::Joker || other.suit == Suit::Joker {
                    std::cmp::Ordering::Equal
                } else {
                    self.suit.cmp(&other.suit)
                }
            }
            ord => ord,
        }
    }
}

impl fmt::Display for Card {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}{}", self.suit, self.rank)
    }
}

/// 牌型
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub enum CardType {
    Single,           // 单张
    Pair,             // 对子
    Triple,           // 三张
    TripleWithSingle, // 三带一
    TripleWithPair,   // 三带二
    Straight,         // 顺子 (5张及以上连续单牌)
    ConsecutivePairs, // 连对 (3对及以上连续对子)
    Airplane,         // 飞机 (2个及以上连续三张)
    AirplaneWithSingle, // 飞机带单
    AirplaneWithPair,   // 飞机带对
    Bomb,             // 炸弹 (4张相同)
    Rocket,           // 火箭 (大小王)
    FourWithTwo,      // 四带二 (单)
    FourWithTwoPairs, // 四带二 (对)
}

impl fmt::Display for CardType {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            CardType::Single => write!(f, "单张"),
            CardType::Pair => write!(f, "对子"),
            CardType::Triple => write!(f, "三张"),
            CardType::TripleWithSingle => write!(f, "三带一"),
            CardType::TripleWithPair => write!(f, "三带二"),
            CardType::Straight => write!(f, "顺子"),
            CardType::ConsecutivePairs => write!(f, "连对"),
            CardType::Airplane => write!(f, "飞机"),
            CardType::AirplaneWithSingle => write!(f, "飞机带单"),
            CardType::AirplaneWithPair => write!(f, "飞机带对"),
            CardType::Bomb => write!(f, "炸弹"),
            CardType::Rocket => write!(f, "火箭"),
            CardType::FourWithTwo => write!(f, "四带二"),
            CardType::FourWithTwoPairs => write!(f, "四带两对"),
        }
    }
}
