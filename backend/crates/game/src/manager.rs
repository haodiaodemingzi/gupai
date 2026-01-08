//! 游戏管理器

use crate::game::GameState;
use crate::player::Player;
use crate::error::GameError;
use crate::settlement::Settlement;
use std::collections::HashMap;
use uuid::Uuid;

/// 游戏管理器
/// 负责管理所有房间的游戏状态
pub struct GameManager {
    /// 房间ID到游戏状态的映射
    games: HashMap<String, GameState>,
}

impl GameManager {
    pub fn new() -> Self {
        Self {
            games: HashMap::new(),
        }
    }

    /// 创建新游戏
    pub fn create_game(&mut self, room_id: String) -> Result<&mut GameState, GameError> {
        if self.games.contains_key(&room_id) {
            return Err(GameError::Other("房间已存在游戏".to_string()));
        }

        let game = GameState::new(room_id.clone());
        self.games.insert(room_id.clone(), game);

        Ok(self.games.get_mut(&room_id).unwrap())
    }

    /// 获取游戏状态
    pub fn get_game(&self, room_id: &str) -> Option<&GameState> {
        self.games.get(room_id)
    }

    /// 获取游戏状态 (可变)
    pub fn get_game_mut(&mut self, room_id: &str) -> Option<&mut GameState> {
        self.games.get_mut(room_id)
    }

    /// 添加玩家到游戏
    pub fn add_player(&mut self, room_id: &str, player: Player) -> Result<(), GameError> {
        let game = self.games.get_mut(room_id)
            .ok_or_else(|| GameError::RoomNotFound(room_id.to_string()))?;

        game.add_player(player)
    }

    /// 开始游戏
    pub fn start_game(&mut self, room_id: &str) -> Result<(), GameError> {
        let game = self.games.get_mut(room_id)
            .ok_or_else(|| GameError::RoomNotFound(room_id.to_string()))?;

        // 触发发牌
        let mut deck = crate::deck::Deck::new();
        deck.shuffle();

        let (cards1, cards2, cards3, landlord_cards) = deck.deal();
        game.landlord_cards = landlord_cards;

        let player_ids: Vec<_> = game.players.keys().cloned().collect();

        if player_ids.len() != 3 {
            return Err(GameError::Other("玩家数量不对".to_string()));
        }

        // 发牌
        game.players.get_mut(&player_ids[0]).unwrap().add_cards(cards1);
        game.players.get_mut(&player_ids[1]).unwrap().add_cards(cards2);
        game.players.get_mut(&player_ids[2]).unwrap().add_cards(cards3);

        game.phase = crate::game::GamePhase::Bidding;

        Ok(())
    }

    /// 叫地主
    pub fn bid_landlord(&mut self, room_id: &str, player_id: Uuid) -> Result<(), GameError> {
        let game = self.games.get_mut(room_id)
            .ok_or_else(|| GameError::RoomNotFound(room_id.to_string()))?;

        game.bid_landlord(player_id)
    }

    /// 出牌
    pub fn play_cards(&mut self, room_id: &str, player_id: Uuid, cards: Vec<crate::card::Card>) -> Result<(), GameError> {
        let game = self.games.get_mut(room_id)
            .ok_or_else(|| GameError::RoomNotFound(room_id.to_string()))?;

        game.play_cards(player_id, cards)
    }

    /// 过牌
    pub fn pass(&mut self, room_id: &str, player_id: Uuid) -> Result<(), GameError> {
        let game = self.games.get_mut(room_id)
            .ok_or_else(|| GameError::RoomNotFound(room_id.to_string()))?;

        game.pass(player_id)
    }

    /// 检查游戏是否结束
    pub fn is_game_finished(&self, room_id: &str) -> bool {
        if let Some(game) = self.games.get(room_id) {
            game.phase == crate::game::GamePhase::Finished
        } else {
            false
        }
    }

    /// 获取结算信息
    pub fn get_settlement(&self, room_id: &str) -> Option<Settlement> {
        let game = self.games.get(room_id)?;

        if game.phase != crate::game::GamePhase::Finished {
            return None;
        }

        Some(game.calculate_settlement())
    }

    /// 移除游戏
    pub fn remove_game(&mut self, room_id: &str) {
        self.games.remove(room_id);
    }

    /// 获取所有游戏房间ID
    pub fn get_all_room_ids(&self) -> Vec<String> {
        self.games.keys().cloned().collect()
    }
}
