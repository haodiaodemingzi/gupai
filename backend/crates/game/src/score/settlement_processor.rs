//! 结算处理器

use crate::error::GameError;
use crate::game::GameState;
use crate::player::Player;
use crate::settlement::{Settlement, SettlementCalculator};
use doudizhu_wallet::{ScoreRecord, ScoreService, RoomRules, RoomRulesService};
use serde::{Deserialize, Serialize};
use uuid::Uuid;
use chrono::Utc;

/// 结算请求
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SettlementRequest {
    pub room_id: String,
    pub game_session_id: Uuid,
}

/// 结算结果
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SettlementResult {
    pub room_id: String,
    pub game_session_id: Uuid,
    pub settlement: Settlement,
    pub score_records: Vec<ScoreRecord>,
}

/// 结算处理器
pub struct SettlementProcessor {
    pub score_service: ScoreService,
    pub rules_service: RoomRulesService,
}

impl SettlementProcessor {
    pub fn new(score_service: ScoreService, rules_service: RoomRulesService) -> Self {
        Self {
            score_service,
            rules_service,
        }
    }

    /// 处理结算
    pub fn process_settlement(
        &self,
        game_state: &GameState,
        request: SettlementRequest,
    ) -> Result<SettlementResult, GameError> {
        // 1. 获取房间规则
        let rules = self.rules_service.get_rules(&request.room_id)
            .ok_or_else(|| GameError::Other("房间规则不存在".to_string()))?;

        // 2. 计算结算
        let players: Vec<&Player> = game_state.players.values().collect();

        // 获取结算信息
        let settlement = game_state.calculate_settlement();

        // 3. 创建积分记录
        let mut score_records = Vec::new();

        for player_score in &settlement.scores {
            let score_record = ScoreRecord {
                id: Uuid::new_v4(),
                user_id: player_score.player_id,
                room_id: request.room_id.clone(),
                game_session_id: request.game_session_id,
                score_change: player_score.score_change,
                final_score: player_score.final_score,
                multiplier: settlement.total_multiplier,
                bomb_count: settlement.bomb_count,
                rocket_count: settlement.rocket_count,
                is_winner: player_score.is_winner,
                created_at: Utc::now(),
            };

            // 保存积分记录
            if let Err(e) = self.score_service.record_score(score_record.clone()) {
                return Err(GameError::Other(format!("记录积分失败: {}", e)));
            }

            score_records.push(score_record);
        }

        // 4. 返回结果
        Ok(SettlementResult {
            room_id: request.room_id,
            game_session_id: request.game_session_id,
            settlement,
            score_records,
        })
    }

    /// 获取用户积分历史
    pub fn get_user_score_history(
        &self,
        user_id: Uuid,
        limit: usize,
    ) -> Vec<ScoreRecord> {
        self.score_service.get_score_history(user_id, limit)
    }

    /// 获取房间排行
    pub fn get_room_leaderboard(
        &self,
        room_id: &str,
        limit: usize,
    ) -> Vec<ScoreRecord> {
        self.score_service.get_room_leaderboard(room_id, limit)
    }
}
