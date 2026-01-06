//! 钱包流水数据访问对象

use sqlx::{PgPool, Row};
use uuid::Uuid;
use crate::models::{WalletLedger, WalletTransaction, TransactionHistory};
use anyhow::{Result, Context};

pub struct LedgerDao {
    pool: PgPool,
}

impl LedgerDao {
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    /// 记录流水
    pub async fn record(
        &self,
        user_id: &Uuid,
        amount: i64,
        balance_after: i64,
        r#type: &str,
        order_id: Option<String>,
        room_id: Option<Uuid>,
        description: Option<String>,
    ) -> Result<WalletLedger> {
        let ledger = sqlx::query_as!(
            WalletLedger,
            r#"
            INSERT INTO wallet_ledgers
            (user_id, amount, balance_after, type, order_id, room_id, description)
            VALUES ($1, $2, $3, $4, $5, $6, $7)
            RETURNING *
            "#,
            user_id,
            amount,
            balance_after,
            r#type,
            order_id,
            room_id,
            description
        )
        .fetch_one(&self.pool)
        .await
        .context("Failed to record ledger")?;

        Ok(ledger)
    }

    /// 获取交易历史
    pub async fn get_history(
        &self,
        user_id: &Uuid,
        page: i64,
        per_page: i64,
    ) -> Result<TransactionHistory> {
        let offset = (page - 1) * per_page;

        // 获取总数
        let total_count: i64 = sqlx::query!(
            "SELECT COUNT(*) as count FROM wallet_ledgers WHERE user_id = $1",
            user_id
        )
        .fetch_one(&self.pool)
        .await
        .context("Failed to count ledgers")?
        .count;

        // 获取分页数据
        let rows = sqlx::query!(
            r#"
            SELECT id, amount, balance_after, type, description, created_at
            FROM wallet_ledgers
            WHERE user_id = $1
            ORDER BY created_at DESC
            LIMIT $2 OFFSET $3
            "#,
            user_id,
            per_page,
            offset
        )
        .fetch_all(&self.pool)
        .await
        .context("Failed to get ledger history")?;

        let transactions = rows
            .into_iter()
            .map(|row| WalletTransaction {
                ledger_id: row.id,
                amount: row.amount,
                balance_after: row.balance_after,
                r#type: row.r#type,
                description: row.description,
                created_at: row.created_at,
            })
            .collect();

        Ok(TransactionHistory {
            transactions,
            total_count,
            page,
            per_page,
        })
    }

    /// 获取用户流水数量
    pub async fn count_by_user(&self, user_id: &Uuid) -> Result<i64> {
        let count: i64 = sqlx::query!(
            "SELECT COUNT(*) as count FROM wallet_ledgers WHERE user_id = $1",
            user_id
        )
        .fetch_one(&self.pool)
        .await
        .context("Failed to count user ledgers")?
        .count;

        Ok(count)
    }
}
