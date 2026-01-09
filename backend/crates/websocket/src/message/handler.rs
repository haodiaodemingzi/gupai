//! 消息处理器

use crate::message::{Message, Response, GameMessage, PlayerScoreResult};
use crate::websocket::router::MessageRouter;
use doudizhu_game::{GameManager, Player, PlayerRole, PlayerState, Card, Suit, Rank, GamePhase, SettlementProcessor};
use serde_json;
use tokio::sync::mpsc;
use tracing::{info, warn, error};
use uuid::Uuid;

/// 消息处理器
pub struct MessageHandler {
    pub sender: mpsc::UnboundedSender<String>,
    /// 游戏管理器 (全局共享)
    pub game_manager: std::sync::Arc<std::sync::Mutex<GameManager>>,
    /// 结算处理器
    pub settlement_processor: SettlementProcessor,
}

/// 将卡牌字符串转换为卡牌对象
fn parse_card(card_str: &str) -> Result<Card, String> {
    if card_str.len() < 2 {
        return Err(format!("无效的卡牌格式: {}", card_str));
    }

    // 处理大小王
    if card_str == "小王" {
        return Ok(Card::new(Suit::Joker, Rank::SmallJoker));
    }
    if card_str == "大王" {
        return Ok(Card::new(Suit::Joker, Rank::BigJoker));
    }

    // 解析花色
    let (suit_str, rank_str) = card_str.split_at(card_str.len() - 1);
    let suit = match suit_str {
        "♠" => Suit::Spade,
        "♥" => Suit::Heart,
        "♦" => Suit::Diamond,
        "♣" => Suit::Club,
        _ => return Err(format!("无效的花色: {}", suit_str)),
    };

    // 解析点数
    let rank = match rank_str {
        "3" => Rank::Three,
        "4" => Rank::Four,
        "5" => Rank::Five,
        "6" => Rank::Six,
        "7" => Rank::Seven,
        "8" => Rank::Eight,
        "9" => Rank::Nine,
        "10" => Rank::Ten,
        "J" => Rank::Jack,
        "Q" => Rank::Queen,
        "K" => Rank::King,
        "A" => Rank::Ace,
        "2" => Rank::Two,
        _ => return Err(format!("无效的点数: {}", rank_str)),
    };

    Ok(Card::new(suit, rank))
}

/// 将卡牌对象转换为字符串
fn card_to_string(card: &Card) -> String {
    format!("{}", card)
}

impl MessageHandler {
    pub fn new(
        sender: mpsc::UnboundedSender<String>,
        game_manager: std::sync::Arc<std::sync::Mutex<GameManager>>,
        settlement_processor: SettlementProcessor,
    ) -> Self {
        Self {
            sender,
            game_manager,
            settlement_processor,
        }
    }

    /// 处理消息
    pub async fn handle(&self, message: Message, user_id: &str) -> Result<Response<()>, String> {
        info!("处理消息: {:?}, 用户: {}", message, user_id);

        match message {
            Message::Ping => {
                Ok(Response::success(()))
            }
            Message::Pong => {
                Ok(Response::success(()))
            }
            Message::JoinRoom { room_id } => {
                info!("用户 {} 加入房间: {}", user_id, room_id);
                let mut manager = self.game_manager.lock().map_err(|e: std::sync::PoisonError<_>| e.to_string())?;

                // 创建玩家
                let player_id = Uuid::parse_str(user_id)
                    .map_err(|_| format!("无效的玩家ID: {}", user_id))?;

                // 如果游戏不存在，创建游戏
                if manager.get_game(&room_id).is_none() {
                    manager.create_game(room_id.clone())
                        .map_err(|e| format!("创建游戏失败: {}", e))?;
                }

                // 添加玩家到游戏
                let player = Player::new(player_id, format!("Player-{}", &user_id[..8]));
                manager.add_player(&room_id, player)
                    .map_err(|e| format!("加入房间失败: {}", e))?;

                info!("用户 {} 成功加入房间: {}", user_id, room_id);
                Ok(Response::success(()))
            }
            Message::LeaveRoom { room_id } => {
                info!("用户 {} 离开房间: {}", user_id, room_id);
                // TODO: 实现离开房间逻辑
                // 目前只是记录日志，实际移除逻辑需要配合房间管理系统
                Ok(Response::success(()))
            }
            Message::StartGame { room_id } => {
                info!("开始游戏: {}", room_id);
                let result = self.start_game(room_id).await?;
                Ok(Response::success(result))
            }
            Message::LandlordCall { room_id } => {
                info!("用户 {} 叫地主: {}", user_id, room_id);
                let result = self.call_landlord(room_id, user_id.to_string()).await?;
                Ok(Response::success(result))
            }
            Message::PlayCards { room_id, cards } => {
                info!("用户 {} 出牌: {}, cards: {:?}", user_id, room_id, cards);
                let result = self.play_cards(room_id, user_id.to_string(), cards).await?;
                Ok(Response::success(result))
            }
            Message::PassTurn { room_id } => {
                info!("用户 {} 不出: {}", user_id, room_id);
                let result = self.pass_turn(room_id, user_id.to_string()).await?;
                Ok(Response::success(result))
            }
            Message::ShuffleRequest { room_id } => {
                info!("洗牌请求: {}", room_id);
                self.handle_shuffle(room_id).await?;
                Ok(Response::success(()))
            }
            Message::Error { code, message } => {
                error!("错误消息: {}, {}", code, message);
                Ok(Response::success(()))
            }
            Message::System { message } => {
                info!("系统消息: {}", message);
                Ok(Response::success(()))
            }
        }
    }

    /// 开始游戏
    async fn start_game(&self, room_id: String) -> Result<(), String> {
        let mut manager = self.game_manager.lock().map_err(|e: std::sync::PoisonError<_>| e.to_string())?;

        // 检查游戏是否已存在
        if manager.get_game(&room_id).is_none() {
            manager.create_game(room_id.clone())
                .map_err(|e| format!("创建游戏失败: {}", e))?;
        }

        info!("开始游戏: {}", room_id);

        // 触发开始游戏逻辑（洗牌发牌）
        if let Err(e) = manager.start_game(&room_id) {
            return Err(format!("开始游戏失败: {}", e));
        }

        // 获取游戏状态
        let game = manager.get_game(&room_id)
            .ok_or_else(|| format!("游戏不存在: {}", room_id))?;

        // 获取当前玩家（user_id对应的玩家）
        let user_uuid = Uuid::parse_str(&room_id)
            .map_err(|_| "无效的UUID格式".to_string())?;
        // 注意：这里应该根据实际user_id查找，这里只是示例
        // 实际应该从连接信息中获取当前用户的ID

        // 找到第一个玩家作为示例
        let first_player = game.players.values().next()
            .ok_or("没有玩家")?;

        // 序列化当前玩家的手牌
        let hand_cards: Vec<String> = first_player.cards.iter()
            .map(card_to_string)
            .collect();

        // 序列化底牌
        let bottom_cards: Vec<String> = game.landlord_cards.iter()
            .map(card_to_string)
            .collect();

        // 查找地主ID
        let landlord_id = game.players.values()
            .find(|p| p.role == Some(PlayerRole::Landlord))
            .map(|p| p.id);

        let response = GameMessage::GameStart {
            room_id: room_id.clone(),
            hand_cards,
            bottom_cards,
            landlord_id,
        };

        let json = serde_json::to_string(&response)
            .map_err(|e| e.to_string())?;

        self.sender.send(json).map_err(|e| e.to_string())?;

        info!("游戏开始消息已发送: {}", room_id);
        Ok(())
    }

    /// 叫地主
    async fn call_landlord(&self, room_id: String, user_id: String) -> Result<(), String> {
        let mut manager = self.game_manager.lock().map_err(|e: std::sync::PoisonError<_>| e.to_string())?;

        let player_id = Uuid::parse_str(&user_id)
            .map_err(|_| format!("无效的玩家ID: {}", user_id))?;

        match manager.bid_landlord(&room_id, player_id) {
            Ok(_) => {
                info!("用户 {} 叫地主成功: {}", user_id, room_id);

                // 获取游戏状态并查找地主
                if let Some(game) = manager.get_game(&room_id) {
                    let landlord_id = game.players.values()
                        .find(|p| p.role == Some(PlayerRole::Landlord))
                        .map(|p| p.id);

                    // 如果叫地主成功，发送游戏开始消息
                    if let Some(landlord) = landlord_id {
                        // 获取地主的手牌（包括底牌）
                        if let Some(landlord_player) = game.players.get(&landlord) {
                            let hand_cards: Vec<String> = landlord_player.cards.iter()
                                .map(card_to_string)
                                .collect();

                            let bottom_cards: Vec<String> = game.landlord_cards.iter()
                                .map(card_to_string)
                                .collect();

                            let response = GameMessage::GameStart {
                                room_id: room_id.clone(),
                                hand_cards,
                                bottom_cards,
                                landlord_id: Some(landlord),
                            };

                            let json = serde_json::to_string(&response)
                                .map_err(|e| e.to_string())?;

                            self.sender.send(json).map_err(|e| e.to_string())?;
                        }
                    }
                }

                Ok(())
            }
            Err(e) => {
                Err(format!("叫地主失败: {}", e))
            }
        }
    }

    /// 出牌
    async fn play_cards(&self, room_id: String, user_id: String, cards: Vec<String>) -> Result<(), String> {
        let mut manager = self.game_manager.lock().map_err(|e: std::sync::PoisonError<_>| e.to_string())?;

        // 将用户ID转换为UUID
        let player_id = Uuid::parse_str(&user_id)
            .map_err(|_| format!("无效的玩家ID: {}", user_id))?;

        // 保存卡牌字符串的副本用于广播
        let cards_for_broadcast = cards.clone();

        // 将卡牌字符串转换为Card对象
        let mut card_objects = Vec::new();
        for card_str in cards {
            let card = parse_card(&card_str)
                .map_err(|e| format!("卡牌转换失败: {}", e))?;
            card_objects.push(card);
        }

        match manager.play_cards(&room_id, player_id, card_objects.clone()) {
            Ok(_) => {
                info!("出牌成功: {} -> {}", user_id, room_id);

                // 广播出牌消息给其他玩家
                let response = GameMessage::PlayCardsBroadcast {
                    room_id: room_id.clone(),
                    player_id,
                    cards: cards_for_broadcast,
                    card_type: "Single".to_string(), // TODO: 实现牌型分析
                };

                let json = serde_json::to_string(&response)
                    .map_err(|e| e.to_string())?;

                self.sender.send(json).map_err(|e| e.to_string())?;

                // 检查游戏是否结束
                if manager.is_game_finished(&room_id) {
                    self.send_game_over(&mut manager, &room_id).await?;
                }

                Ok(())
            }
            Err(e) => {
                Err(format!("出牌失败: {}", e))
            }
        }
    }

    /// 过牌
    async fn pass_turn(&self, room_id: String, user_id: String) -> Result<(), String> {
        let mut manager = self.game_manager.lock().map_err(|e: std::sync::PoisonError<_>| e.to_string())?;

        let player_id = Uuid::parse_str(&user_id)
            .map_err(|_| format!("无效的玩家ID: {}", user_id))?;

        match manager.pass(&room_id, player_id) {
            Ok(_) => {
                info!("过牌成功: {} -> {}", user_id, room_id);
                Ok(())
            }
            Err(e) => {
                Err(format!("过牌失败: {}", e))
            }
        }
    }

    /// 处理洗牌请求
    async fn handle_shuffle(&self, room_id: String) -> Result<(), String> {
        use doudizhu_game::Deck;

        let mut deck = Deck::new();
        deck.shuffle();

        // 生成随机种子用于验证
        let seed = format!("{:?}", std::time::SystemTime::now());

        // 发送洗牌完成消息
        let response = GameMessage::ShuffleDone {
            room_id,
            shuffled: true,
            seed: Some(seed),
        };

        let json = serde_json::to_string(&response)
            .map_err(|e| e.to_string())?;

        self.sender.send(json).map_err(|e| e.to_string())?;

        Ok(())
    }

    /// 发送游戏结束消息
    async fn send_game_over<'a>(&'a self, manager: &'a mut std::sync::MutexGuard<'_, GameManager>, room_id: &'a str) -> Result<(), String> {
        let game = manager.get_game(room_id)
            .ok_or_else(|| format!("游戏不存在: {}", room_id))?;

        // 生成游戏会话ID
        let game_session_id = Uuid::new_v4();

        // 使用结算处理器计算并存储积分
        let settlement = self.settlement_processor
            .process_settlement(manager, room_id, game_session_id)
            .await
            .map_err(|e| format!("结算处理失败: {}", e))?;

        // 生成玩家结算结果
        let scores = settlement.scores.iter().map(|ps| {
            PlayerScoreResult {
                player_id: ps.player_id,
                nickname: ps.nickname.clone(),
                is_winner: ps.is_winner,
                score_change: ps.score_change,
            }
        }).collect();

        // 确定胜利者
        let winner = game.players.values()
            .find(|p| p.state == PlayerState::Finished)
            .ok_or("没有胜利者")?;

        let response = GameMessage::GameOver {
            room_id: room_id.to_string(),
            winner_id: winner.id,
            winner_role: match winner.role {
                Some(PlayerRole::Landlord) => "Landlord".to_string(),
                Some(PlayerRole::Peasant) => "Peasant".to_string(),
                None => "Unknown".to_string(),
            },
            scores,
            bomb_count: settlement.bomb_count,
            rocket_count: settlement.rocket_count,
            total_multiplier: settlement.total_multiplier,
        };

        let json = serde_json::to_string(&response)
            .map_err(|e| e.to_string())?;

        self.sender.send(json).map_err(|e| e.to_string())?;

        info!("游戏结束消息已发送: {}, 结算已存储", room_id);
        Ok(())
    }

    /// 广播游戏消息
    pub async fn broadcast_game_message(&self, message: GameMessage) -> Result<(), String> {
        let json = serde_json::to_string(&message)
            .map_err(|e| e.to_string())?;

        self.sender.send(json).map_err(|e| e.to_string())?;

        Ok(())
    }

    /// 发送响应
    pub async fn send_response<T>(&self, response: Response<T>) -> Result<(), String>
    where
        T: serde::Serialize,
    {
        let json = serde_json::to_string(&response)
            .map_err(|e| e.to_string())?;

        self.sender.send(json).map_err(|e| e.to_string())
    }

    /// 发送成功响应
    pub async fn send_success<T>(&self, data: T) -> Result<(), String>
    where
        T: serde::Serialize,
    {
        self.send_response(Response::success(data)).await
    }

    /// 发送错误响应
    pub async fn send_error(&self, message: String) -> Result<(), String> {
        self.send_response::<()>(Response::error(message)).await
    }
}
