//! 钱包数据模型

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use sqlx::FromRow;
use uuid::Uuid;

#[derive(Debug, Clone, FromRow, Serialize, Deserialize)]
pub struct Wallet {
    pub user_id: Uuid,
    pub balance: i64,
    pub frozen: i64,
    pub version: i32,
    pub updated_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct WalletBalance {
    pub user_id: Uuid,
    pub balance: i64,
    pub frozen: i64,
    pub available: i64, // balance - frozen
}

impl Wallet {
    /// 获取可用余额
    pub fn available_balance(&self) -> i64 {
        self.balance - self.frozen
    }

    /// 检查余额是否充足
    pub fn has_sufficient_balance(&self, amount: i64) -> bool {
        self.available_balance() >= amount
    }

    /// 检查是否被冻结
    pub fn is_frozen(&self) -> bool {
        self.frozen > 0
    }
}
