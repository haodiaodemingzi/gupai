//! 钱包模块

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

/// 钱包
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Wallet {
    pub id: Uuid,
    pub user_id: Uuid,
    pub balance: i64,
    pub version: i32, // 乐观锁版本号
    pub created_at: DateTime<Utc>,
    pub updated_at: DateTime<Utc>,
}

impl Wallet {
    pub fn new(user_id: Uuid) -> Self {
        let now = Utc::now();
        Self {
            id: Uuid::new_v4(),
            user_id,
            balance: 0,
            version: 1,
            created_at: now,
            updated_at: now,
        }
    }

    /// 增加余额
    pub fn add_balance(&mut self, amount: i64) -> Result<(), String> {
        if amount <= 0 {
            return Err("金额必须为正数".to_string());
        }
        self.balance += amount;
        self.version += 1;
        self.updated_at = Utc::now();
        Ok(())
    }

    /// 减少余额
    pub fn subtract_balance(&mut self, amount: i64) -> Result<(), String> {
        if amount <= 0 {
            return Err("金额必须为正数".to_string());
        }
        if self.balance < amount {
            return Err("余额不足".to_string());
        }
        self.balance -= amount;
        self.version += 1;
        self.updated_at = Utc::now();
        Ok(())
    }

    /// 检查余额是否足够
    pub fn has_sufficient_balance(&self, amount: i64) -> bool {
        self.balance >= amount
    }
}

/// 钱包服务（内存版本用于演示）
#[derive(Clone)]
pub struct WalletService;

impl WalletService {
    pub fn new() -> Self {
        Self
    }

    /// 创建钱包
    pub fn create_wallet(&self, user_id: Uuid) -> Wallet {
        Wallet::new(user_id)
    }

    /// 获取钱包
    pub fn get_wallet(&self, _user_id: Uuid) -> Option<Wallet> {
        // TODO: 从数据库获取
        None
    }
}
