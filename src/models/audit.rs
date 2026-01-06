//! 审计日志数据模型

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use sqlx::FromRow;
use uuid::Uuid;

#[derive(Debug, Clone, FromRow, Serialize, Deserialize)]
pub struct AuditLog {
    pub id: i64,
    pub actor: Uuid,
    pub action: String,
    pub target: Uuid,
    pub delta: i64,
    pub metadata: Option<serde_json::Value>,
    pub created_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct NewAuditLog {
    pub actor: Uuid,
    pub action: String,
    pub target: Uuid,
    pub delta: i64,
    pub metadata: Option<serde_json::Value>,
}

impl AuditLog {
    /// 获取操作类型
    pub fn action_type(&self) -> &str {
        &self.action
    }

    /// 检查是否为增加操作
    pub fn is_increase(&self) -> bool {
        self.delta > 0
    }

    /// 检查是否为减少操作
    pub fn is_decrease(&self) -> bool {
        self.delta < 0
    }
}
