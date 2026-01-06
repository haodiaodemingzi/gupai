//! 钱包流水数据模型

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use sqlx::FromRow;
use uuid::Uuid;

#[derive(Debug, Clone, FromRow, Serialize, Deserialize)]
pub struct WalletLedger {
    pub id: i64,
    pub user_id: Uuid,
    pub amount: i64,
    pub balance_after: i64,
    pub r#type: String,
    pub order_id: Option<String>,
    pub room_id: Option<Uuid>,
    pub description: Option<String>,
    pub created_at: DateTime<Utc>,
}

#[derive(Debug, Serialize, Deserialize)]
pub struct WalletTransaction {
    pub ledger_id: i64,
    pub amount: i64,
    pub balance_after: i64,
    pub r#type: String,
    pub description: Option<String>,
    pub created_at: DateTime<Utc>,
}

#[derive(Debug, Serialize, Deserialize)]
pub struct TransactionHistory {
    pub transactions: Vec<WalletTransaction>,
    pub total_count: i64,
    pub page: i64,
    pub per_page: i64,
}

impl WalletLedger {
    /// 检查是否为收入
    pub fn is_income(&self) -> bool {
        self.amount > 0
    }

    /// 检查是否为支出
    pub fn is_expense(&self) -> bool {
        self.amount < 0
    }
}
