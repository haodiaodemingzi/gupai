//! 交易流水模块

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

/// 交易类型
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum TransactionType {
    Deposit,    // 充值
    Withdraw,   // 提现
    GameWin,    // 游戏胜利
    GameLoss,   // 游戏失败
    Transfer,   // 转账
    System,     // 系统调整
}

/// 交易状态
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum TransactionStatus {
    Pending,    // 待处理
    Completed,  // 已完成
    Failed,     // 失败
    Cancelled,  // 已取消
}

/// 交易记录
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Transaction {
    pub id: Uuid,
    pub wallet_id: Uuid,
    pub transaction_type: TransactionType,
    pub amount: i64,
    pub balance_before: i64,
    pub balance_after: i64,
    pub status: TransactionStatus,
    pub description: Option<String>,
    pub related_user_id: Option<Uuid>, // 相关用户ID（转账、游戏等）
    pub created_at: DateTime<Utc>,
}

impl Transaction {
    pub fn new(
        wallet_id: Uuid,
        transaction_type: TransactionType,
        amount: i64,
        balance_before: i64,
        balance_after: i64,
    ) -> Self {
        Self {
            id: Uuid::new_v4(),
            wallet_id,
            transaction_type,
            amount,
            balance_before,
            balance_after,
            status: TransactionStatus::Completed,
            description: None,
            related_user_id: None,
            created_at: Utc::now(),
        }
    }

    pub fn with_description(mut self, description: String) -> Self {
        self.description = Some(description);
        self
    }

    pub fn with_related_user(mut self, user_id: Uuid) -> Self {
        self.related_user_id = Some(user_id);
        self
    }
}

/// 交易服务
#[derive(Clone)]
pub struct TransactionService;

impl TransactionService {
    pub fn new() -> Self {
        Self
    }

    /// 记录交易
    pub fn record_transaction(&self, transaction: Transaction) -> Result<(), String> {
        // TODO: 持久化到数据库
        println!("记录交易: {:?}, 金额: {}", transaction.transaction_type, transaction.amount);
        Ok(())
    }

    /// 查询交易历史
    pub fn get_transaction_history(&self, _wallet_id: Uuid) -> Vec<Transaction> {
        // TODO: 从数据库查询
        Vec::new()
    }
}
