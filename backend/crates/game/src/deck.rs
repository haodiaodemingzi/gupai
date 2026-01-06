//! 牌堆和洗牌

use crate::card::{Card, Rank, Suit};
use rand::seq::SliceRandom;
use rand::SeedableRng;

/// 牌堆 (54张牌)
#[derive(Debug, Clone)]
pub struct Deck {
    cards: Vec<Card>,
}

impl Deck {
    /// 创建一副新牌
    pub fn new() -> Self {
        let mut cards = Vec::with_capacity(54);

        // 添加普通牌 (4种花色 × 13个点数 = 52张)
        for suit in &[Suit::Spade, Suit::Heart, Suit::Diamond, Suit::Club] {
            for rank in &[
                Rank::Three,
                Rank::Four,
                Rank::Five,
                Rank::Six,
                Rank::Seven,
                Rank::Eight,
                Rank::Nine,
                Rank::Ten,
                Rank::Jack,
                Rank::Queen,
                Rank::King,
                Rank::Ace,
                Rank::Two,
            ] {
                cards.push(Card::new(*suit, *rank));
            }
        }

        // 添加大小王
        cards.push(Card::new(Suit::Joker, Rank::SmallJoker));
        cards.push(Card::new(Suit::Joker, Rank::BigJoker));

        Self { cards }
    }

    /// 洗牌 (Fisher-Yates算法)
    pub fn shuffle(&mut self) {
        let mut rng = rand::rngs::SmallRng::from_entropy();
        self.cards.shuffle(&mut rng);
    }

    /// 发牌 (3人斗地主，每人17张，底牌3张)
    pub fn deal(&mut self) -> (Vec<Card>, Vec<Card>, Vec<Card>, Vec<Card>) {
        if self.cards.len() != 54 {
            panic!("牌堆必须包含54张牌");
        }

        let player1: Vec<_> = self.cards.drain(0..17).collect();
        let player2: Vec<_> = self.cards.drain(0..17).collect();
        let player3: Vec<_> = self.cards.drain(0..17).collect();
        let landlord_cards: Vec<_> = self.cards.drain(0..3).collect();

        (player1, player2, player3, landlord_cards)
    }

    /// 获取剩余牌数
    pub fn remaining(&self) -> usize {
        self.cards.len()
    }
}

impl Default for Deck {
    fn default() -> Self {
        Self::new()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_deck_creation() {
        let deck = Deck::new();
        assert_eq!(deck.remaining(), 54);
    }

    #[test]
    fn test_deck_shuffle() {
        let mut deck = Deck::new();
        let original = deck.cards.clone();

        deck.shuffle();

        // 洗牌后牌的顺序应该改变（极小概率相同）
        assert_ne!(deck.cards, original);
    }

    #[test]
    fn test_deck_deal() {
        let mut deck = Deck::new();
        let (p1, p2, p3, landlord) = deck.deal();

        assert_eq!(p1.len(), 17);
        assert_eq!(p2.len(), 17);
        assert_eq!(p3.len(), 17);
        assert_eq!(landlord.len(), 3);
        assert_eq!(deck.remaining(), 0);
    }
}
