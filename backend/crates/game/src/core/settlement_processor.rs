//! 结算处理器
//!
//! 处理游戏结束的积分计算和存储

use crate::settlement::{Settlement, PlayerScore};
use crate::manager::GameManager;
use doudizhu_wallet::{ScoreRecord, ScoreService, RoomRulesService};
use uuid::Uuid;
use chrono::Utc;

/// 结算处理器
#[derive(Clone)]
pub struct SettlementProcessor {
    pub score_service: ScoreService,
    pub room_rules_service: RoomRulesService,
}

impl SettlementProcessor {
    pub fn new(score_service: ScoreService, room_rules_service: RoomRulesService) -> Self {
        Self {
            score_service,
            room_rules_service,
        }
    }

    /// 处理游戏结算
    pub async fn process_settlement(
        &self,
        game_manager: &GameManager,
        room_id: &str,
        game_session_id: Uuid,
    ) -> Result<Settlement, String> {
        // 获取游戏状态
        let game = game_manager.get_game(room_id)
            .ok_or_else(|| format!("游戏不存在: {}", room_id))?;

        // 获取房间规则
        let room_rules = self.room_rules_service.get_rules(room_id)
            .ok_or_else(|| format!("房间规则不存在: {}", room_id))?;

        // 计算每个玩家的积分变化
        let mut player_scores = Vec::new();

        for player in game.players.values() {
            // 计算基础分
            let base_score = room_rules.base_score;

            // 获取玩家是否胜利
            let is_winner = player.state == crate::player::PlayerState::Finished;

            // 计算积分变化（简化版，实际应该使用SettlementCalculator）
            let score_change = if is_winner {
                base_score * 2 // 胜利者得双倍
            } else {
                -base_score // 失败者扣分
            };

            // 创建积分记录
            let score_record = crate::ScoreRecord {
                id: Uuid::new_v4(),
                user_id: player.id,
                room_id: room_id.to_string(),
                game_session_id,
                score_change,
                final_score: 0, // TODO: 从用户历史积分计算
                multiplier: 1,
                bomb_count: 0,
                rocket_count: 0,
                is_winner,
                created_at: Utc::now(),
            };

            // 存储积分记录
            if let Err(e) = self.score_service.record_score(score_record.clone()) {
                tracing::warn!("存储积分记录失败: {}", e);
            }

            // 添加到结算列表
            player_scores.push(PlayerScore {
                player_id: player.id,
                nickname: player.nickname.clone(),
                role: player.role.clone().unwrap_or(crate::player::PlayerRole::Peasant),
                is_winner,
                score_change: score_record.score_change,
                final_score: score_record.final_score,
            });
        }

        // 创建游戏结算
        let settlement = Settlement {
            room_id: room_id.to_string(),
            winner_id: player_scores.iter()
                .find(|ps| ps.is_winner)
                .map(|ps| ps.player_id)
                .ok_or("没有胜利者")?,
            winner_role: player_scores.iter()
                .find(|ps| ps.is_winner)
                .map(|ps| ps.role.clone())
                .ok_or("没有胜利者角色")?,
            base_score: room_rules.base_score,
            landlord_multiplier: room_rules.landlord_bid_multiplier,
            bomb_count: game.game_bombs.total_bombs,
            rocket_count: game.game_bombs.total_rockets,
            total_multiplier: player_scores.iter()
                .map(|ps| ps.score_change.abs())
                .max()
                .unwrap_or(1) as i32,
            scores: player_scores,
        };

        Ok(settlement)
    }
}
