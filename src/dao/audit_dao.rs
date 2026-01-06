//! 审计日志数据访问对象

use sqlx::{PgPool, Row};
use crate::models::{AuditLog, NewAuditLog};
use anyhow::{Result, Context};
use uuid::Uuid;
use serde_json::Value;

pub struct AuditDao {
    pool: PgPool,
}

impl AuditDao {
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    /// 记录审计日志
    pub async fn log(&self, audit: &NewAuditLog) -> Result<AuditLog> {
        let log = sqlx::query_as!(
            AuditLog,
            r#"
            INSERT INTO audit_logs (actor, action, target, delta, metadata)
            VALUES ($1, $2, $3, $4, $5)
            RETURNING *
            "#,
            audit.actor,
            audit.action,
            audit.target,
            audit.delta,
            audit.metadata
        )
        .fetch_one(&self.pool)
        .await
        .context("Failed to create audit log")?;

        Ok(log)
    }

    /// 获取审计日志
    pub async fn get_by_actor(&self, actor: &Uuid, limit: i64) -> Result<Vec<AuditLog>> {
        let logs = sqlx::query_as!(
            AuditLog,
            "SELECT * FROM audit_logs WHERE actor = $1 ORDER BY created_at DESC LIMIT $2",
            actor,
            limit
        )
        .fetch_all(&self.pool)
        .await
        .context("Failed to get audit logs by actor")?;

        Ok(logs)
    }

    /// 获取审计日志
    pub async fn get_by_target(&self, target: &Uuid, limit: i64) -> Result<Vec<AuditLog>> {
        let logs = sqlx::query_as!(
            AuditLog,
            "SELECT * FROM audit_logs WHERE target = $1 ORDER BY created_at DESC LIMIT $2",
            target,
            limit
        )
        .fetch_all(&self.pool)
        .await
        .context("Failed to get audit logs by target")?;

        Ok(logs)
    }
}
