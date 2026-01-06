//! 房间配置数据访问对象

use sqlx::{PgPool, Row};
use crate::models::{RoomConfig, NewRoomConfig, GameLog, NewGameLog};
use anyhow::{Result, Context};
use uuid::Uuid;

pub struct RoomDao {
    pool: PgPool,
}

impl RoomDao {
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    /// 获取所有激活的房间配置
    pub async fn get_active_configs(&self) -> Result<Vec<RoomConfig>> {
        let configs = sqlx::query_as!(
            RoomConfig,
            "SELECT * FROM room_configs WHERE status = 1 ORDER BY id"
        )
        .fetch_all(&self.pool)
        .await
        .context("Failed to get room configs")?;

        Ok(configs)
    }

    /// 通过ID获取房间配置
    pub async fn get_config_by_id(&self, id: i32) -> Result<Option<RoomConfig>> {
        let config = sqlx::query_as!(
            RoomConfig,
            "SELECT * FROM room_configs WHERE id = $1 AND status = 1",
            id
        )
        .fetch_optional(&self.pool)
        .await
        .context("Failed to get room config")?;

        Ok(config)
    }

    /// 创建房间配置
    pub async fn create_config(&self, config: &NewRoomConfig) -> Result<RoomConfig> {
        let created = sqlx::query_as!(
            RoomConfig,
            r#"
            INSERT INTO room_configs (name, base_score, min_entry_score, max_multiplier, timeout_seconds)
            VALUES ($1, $2, $3, $4, $5)
            RETURNING *
            "#,
            config.name,
            config.base_score,
            config.min_entry_score,
            config.max_multiplier,
            config.timeout_seconds
        )
        .fetch_one(&self.pool)
        .await
        .context("Failed to create room config")?;

        Ok(created)
    }

    /// 创建对局日志
    pub async fn create_game_log(&self, log: &NewGameLog) -> Result<GameLog> {
        let game_log = sqlx::query_as!(
            GameLog,
            r#"
            INSERT INTO game_logs
            (room_config_id, players, winner_type, total_multiplier, bottom_cards, seed, replay_data_url)
            VALUES ($1, $2, $3, $4, $5, $6, $7)
            RETURNING *
            "#,
            log.room_config_id,
            &log.players,
            log.winner_type,
            log.total_multiplier,
            &log.bottom_cards,
            log.seed,
            log.replay_data_url
        )
        .fetch_one(&self.pool)
        .await
        .context("Failed to create game log")?;

        Ok(game_log)
    }

    /// 获取对局日志
    pub async fn get_game_log(&self, id: &Uuid) -> Result<Option<GameLog>> {
        let log = sqlx::query_as!(
            GameLog,
            "SELECT * FROM game_logs WHERE id = $1",
            id
        )
        .fetch_optional(&self.pool)
        .await
        .context("Failed to get game log")?;

        Ok(log)
    }
}
