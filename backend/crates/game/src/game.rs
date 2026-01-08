//! 游戏主逻辑

use crate::card::Card;
use crate::deck::Deck;
use crate::error::GameError;
use crate::player::{Player, PlayerRole, PlayerState};
use crate::rule::{CardAnalysis, GameRules};
use crate::settlement::{GameBombs, Settlement, SettlementCalculator};
use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use uuid::Uuid;

/// 游戏阶段
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum GamePhase {
    Waiting,      // 等待玩家
    Bidding,      // 叫地主
    Playing,      // 游戏中
    Finished,     // 已结束
}

/// 游戏状态
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GameState {
    pub room_id: String,
    pub phase: GamePhase,
    pub players: HashMap<Uuid, Player>,
    pub landlord_cards: Vec<Card>,
    pub current_player: Option<Uuid>,
    pub last_played_cards: Option<(Uuid, Vec<Card>, CardAnalysis)>,
    pub pass_count: usize,
    pub winner: Option<PlayerRole>,
    pub base_score: i32,                  // 底分
    pub landlord_bid_multiplier: i32,     // 叫地主倍数 (1/2/3)
    pub game_bombs: GameBombs,            // 炸弹/火箭统计
}

impl GameState {
    pub fn new(room_id: String) -> Self {
        Self {
            room_id,
            phase: GamePhase::Waiting,
            players: HashMap::new(),
            landlord_cards: Vec::new(),
            current_player: None,
            last_played_cards: None,
            pass_count: 0,
            winner: None,
            base_score: 1,           // 默认底分1
            landlord_bid_multiplier: 1, // 默认叫地主倍数1
            game_bombs: GameBombs::new(),
        }
    }

    /// 添加玩家
    pub fn add_player(&mut self, player: Player) -> Result<(), GameError> {
        if self.players.len() >= 3 {
            return Err(GameError::RoomFull);
        }

        if self.players.contains_key(&player.id) {
            return Err(GameError::AlreadyInGame);
        }

        self.players.insert(player.id, player);

        // 3人满后进入叫地主阶段
        if self.players.len() == 3 {
            self.phase = GamePhase::Bidding;
            self.start_deal()?;
        }

        Ok(())
    }

    /// 发牌
    fn start_deal(&mut self) -> Result<(), GameError> {
        let mut deck = Deck::new();
        deck.shuffle();

        let (cards1, cards2, cards3, landlord_cards) = deck.deal();
        self.landlord_cards = landlord_cards;

        let mut player_ids: Vec<_> = self.players.keys().cloned().collect();

        if player_ids.len() != 3 {
            return Err(GameError::Other("玩家数量不对".to_string()));
        }

        // 发牌给3个玩家
        self.players.get_mut(&player_ids[0]).unwrap().add_cards(cards1);
        self.players.get_mut(&player_ids[1]).unwrap().add_cards(cards2);
        self.players.get_mut(&player_ids[2]).unwrap().add_cards(cards3);

        Ok(())
    }

    /// 叫地主 (简化版：第一个叫的成为地主)
    pub fn bid_landlord(&mut self, player_id: Uuid) -> Result<(), GameError> {
        if self.phase != GamePhase::Bidding {
            return Err(GameError::GameNotStarted);
        }

        if !self.players.contains_key(&player_id) {
            return Err(GameError::PlayerNotFound(player_id.to_string()));
        }

        // 设置地主
        self.players.get_mut(&player_id).unwrap().set_role(PlayerRole::Landlord);

        // 其他玩家为农民
        for (id, player) in self.players.iter_mut() {
            if *id != player_id {
                player.set_role(PlayerRole::Peasant);
            }
        }

        // 地主获得底牌
        self.players.get_mut(&player_id).unwrap().add_cards(self.landlord_cards.clone());

        // 开始游戏
        self.phase = GamePhase::Playing;
        self.current_player = Some(player_id);

        Ok(())
    }

    /// 出牌
    pub fn play_cards(
        &mut self,
        player_id: Uuid,
        cards: Vec<Card>,
    ) -> Result<(), GameError> {
        if self.phase != GamePhase::Playing {
            return Err(GameError::GameNotStarted);
        }

        if self.current_player != Some(player_id) {
            return Err(GameError::NotYourTurn);
        }

        // 验证牌型
        let analysis = GameRules::analyze_cards(&cards)?;

        // 如果不是首出，比较牌型
        if let Some((last_player, last_cards, last_analysis)) = &self.last_played_cards {
            if *last_player != player_id {
                if !GameRules::can_beat(&analysis, last_analysis, cards.len()) {
                    return Err(GameError::InvalidPlay("牌不够大".to_string()));
                }
            }
        }

        // 移除手牌
        let player = self.players.get_mut(&player_id).unwrap();
        player.remove_cards(&cards)?;

        // 检测炸弹/火箭
        let is_finished = player.is_finished();
        drop(player); // 释放借用
        self.check_and_record_bomb(player_id, &cards);

        // 更新游戏状态
        self.last_played_cards = Some((player_id, cards.clone(), analysis));
        self.pass_count = 0;

        // 检查是否出完
        if is_finished {
            // 重新获取 player mutable 引用
            let player = self.players.get_mut(&player_id).unwrap();
            player.state = PlayerState::Finished;
            let role = player.role.unwrap();
            self.winner = Some(role);
            self.phase = GamePhase::Finished;
            return Ok(());
        }

        // 检查是否只有一个玩家还有牌（其他玩家都已出完）
        let active_players: Vec<_> = self.players.values()
            .filter(|p| p.state != PlayerState::Finished)
            .collect();

        if active_players.len() == 1 {
            // 只有一个玩家还有牌，游戏结束
            let last_player = active_players[0];
            let role = last_player.role.unwrap();
            self.winner = Some(role);
            self.phase = GamePhase::Finished;
        }

        // 下一个玩家
        self.next_player();

        Ok(())
    }

    /// 过牌
    pub fn pass(&mut self, player_id: Uuid) -> Result<(), GameError> {
        if self.phase != GamePhase::Playing {
            return Err(GameError::GameNotStarted);
        }

        if self.current_player != Some(player_id) {
            return Err(GameError::NotYourTurn);
        }

        // 如果是首出，不能过
        if self.last_played_cards.is_none() {
            return Err(GameError::InvalidPlay("首出不能过".to_string()));
        }

        // 检查是否连续两次过牌（但第一个出牌的玩家可以重出）
        if self.last_played_cards.as_ref().unwrap().0 == player_id {
            return Err(GameError::InvalidPlay("连续出牌者不能过".to_string()));
        }

        self.players.get_mut(&player_id).unwrap().pass();
        self.pass_count += 1;

        // 连续2人过，清空上次出牌
        if self.pass_count >= 2 {
            self.last_played_cards = None;
            self.pass_count = 0;
        }

        self.next_player();

        Ok(())
    }

    /// 切换到下一个玩家
    fn next_player(&mut self) {
        let current = self.current_player.unwrap();
        let player_ids: Vec<_> = self.players.keys().cloned().collect();

        let pos = player_ids.iter().position(|&id| id == current).unwrap();
        let len = player_ids.len();

        // 找到下一个未结束的玩家
        let mut next_pos = pos;
        for _ in 0..len {
            next_pos = (next_pos + 1) % len;
            let next_id = player_ids[next_pos];

            // 检查玩家是否已结束
            if let Some(player) = self.players.get(&next_id) {
                if player.state != PlayerState::Finished {
                    self.current_player = Some(next_id);
                    break;
                }
            }
        }

        // 重置玩家状态（除了已结束的玩家）
        for player in self.players.values_mut() {
            if player.state == PlayerState::Passed && player.state != PlayerState::Finished {
                player.state = PlayerState::Playing;
            }
        }
    }

    /// 获取玩家
    pub fn get_player(&self, player_id: &Uuid) -> Option<&Player> {
        self.players.get(player_id)
    }

    /// 获取可变玩家
    pub fn get_player_mut(&mut self, player_id: &Uuid) -> Option<&mut Player> {
        self.players.get_mut(player_id)
    }

    /// 设置底分
    pub fn set_base_score(&mut self, score: i32) {
        self.base_score = score.max(1);
    }

    /// 设置叫地主倍数
    pub fn set_landlord_bid_multiplier(&mut self, multiplier: i32) {
        self.landlord_bid_multiplier = multiplier.max(1).min(3);
    }

    /// 检测出牌是否为炸弹或火箭并记录
    pub fn check_and_record_bomb(&mut self, player_id: Uuid, cards: &[Card]) {
        let (bomb_count, rocket_count) = SettlementCalculator::count_bombs_and_rockets(cards);

        if bomb_count > 0 || rocket_count > 0 {
            let card_indices: Vec<usize> = (0..cards.len()).collect();
            self.game_bombs.record_bomb(player_id, card_indices, rocket_count > 0);
        }
    }

    /// 计算游戏结算
    pub fn calculate_settlement(&self) -> Settlement {
        let calculator = SettlementCalculator::new(
            self.base_score,
            self.landlord_bid_multiplier,
        );

        // 找到赢家
        let winner_id = self.players.values()
            .find(|p| p.state == PlayerState::Finished)
            .map(|p| p.id)
            .unwrap_or_else(|| {
                // 如果没人出完牌，按角色判断
                self.players.values()
                    .find(|p| p.role == Some(PlayerRole::Landlord))
                    .map(|p| p.id)
                    .unwrap_or_else(|| self.players.keys().next().cloned().unwrap())
            });

        let players_vec: Vec<_> = self.players.values().collect();

        calculator.calculate_settlement(
            self.room_id.clone(),
            &players_vec,
            winner_id,
            self.game_bombs.total_bombs,
            self.game_bombs.total_rockets,
        )
    }
}
