//! 钱包数据访问对象

use sqlx::{PgPool, Transaction};
use uuid::Uuid;
use crate::models::{Wallet, WalletBalance};
use anyhow::{Result, Context};
use chrono::Utc;

/// 钱包操作错误
#[derive(thiserror::Error, Debug)]
pub enum WalletError {
    #[error("Wallet not found")]
    NotFound,
    #[error("Insufficient balance")]
    InsufficientBalance,
    #[error("Version conflict")]
    VersionConflict,
}

/// 钱包数据访问对象
pub struct WalletDao {
    pool: PgPool,
}

impl WalletDao {
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    /// 获取钱包余额
    pub async fn get_balance(&self, user_id: &Uuid) -> Result<WalletBalance> {
        let wallet = sqlx::query_as!(
            Wallet,
            "SELECT * FROM wallets WHERE user_id = $1",
            user_id
        )
        .fetch_optional(&self.pool)
        .await
        .context("Failed to get wallet")?;

        if let Some(w) = wallet {
            Ok(WalletBalance {
                user_id: w.user_id,
                balance: w.balance,
                frozen: w.frozen,
                available: w.balance - w.frozen,
            })
        } else {
            // 创建新钱包
            let new_wallet = self.create_wallet(user_id).await?;
            Ok(WalletBalance {
                user_id: new_wallet.user_id,
                balance: new_wallet.balance,
                frozen: new_wallet.frozen,
                available: new_wallet.available_balance(),
            })
        }
    }

    /// 创建钱包
    pub async fn create_wallet(&self, user_id: &Uuid) -> Result<Wallet> {
        let wallet = sqlx::query_as!(
            Wallet,
            r#"
            INSERT INTO wallets (user_id, balance, frozen, version)
            VALUES ($1, 0, 0, 0)
            RETURNING *
            "#,
            user_id
        )
        .fetch_one(&self.pool)
        .await
        .context("Failed to create wallet")?;

        Ok(wallet)
    }

    /// 使用乐观锁扣减积分
    pub async fn deduct_with_version(
        &self,
        user_id: &Uuid,
        amount: i64,
        expected_version: i32,
    ) -> Result<()> {
        let mut tx = self.pool.begin().await?;

        // 获取当前钱包状态（锁定行）
        let wallet = sqlx::query!(
            "SELECT balance, version FROM wallets WHERE user_id = $1 FOR UPDATE",
            user_id
        )
        .fetch_optional(&mut *tx)
        .await
        .context("Failed to lock wallet")?;

        let Some(wallet) = wallet else {
            return Err(WalletError::NotFound.into());
        };

        // 检查余额
        if wallet.balance < amount {
            return Err(WalletError::InsufficientBalance.into());
        }

        // 乐观锁更新
        let updated = sqlx::query!(
            r#"
            UPDATE wallets
            SET balance = balance - $1,
                version = version + 1,
                updated_at = NOW()
            WHERE user_id = $2 AND version = $3
            "#,
            amount,
            user_id,
            wallet.version
        )
        .execute(&mut *tx)
        .await
        .context("Failed to deduct points")?;

        if updated.rows_affected() == 0 {
            return Err(WalletError::VersionConflict.into());
        }

        tx.commit().await?;
        Ok(())
    }

    /// 使用乐观锁增加积分
    pub async fn add_with_version(
        &self,
        user_id: &Uuid,
        amount: i64,
        expected_version: i32,
    ) -> Result<()> {
        let mut tx = self.pool.begin().await?;

        let wallet = sqlx::query!(
            "SELECT balance, version FROM wallets WHERE user_id = $1 FOR UPDATE",
            user_id
        )
        .fetch_optional(&mut *tx)
        .await
        .context("Failed to lock wallet")?;

        let Some(wallet) = wallet else {
            return Err(WalletError::NotFound.into());
        };

        let updated = sqlx::query!(
            r#"
            UPDATE wallets
            SET balance = balance + $1,
                version = version + 1,
                updated_at = NOW()
            WHERE user_id = $2 AND version = $3
            "#,
            amount,
            user_id,
            wallet.version
        )
        .execute(&mut *tx)
        .await
        .context("Failed to add points")?;

        if updated.rows_affected() == 0 {
            return Err(WalletError::VersionConflict.into());
        }

        tx.commit().await?;
        Ok(())
    }

    /// 冻结积分
    pub async fn freeze(
        &self,
        user_id: &Uuid,
        amount: i64,
        expected_version: i32,
    ) -> Result<()> {
        let mut tx = self.pool.begin().await?;

        let wallet = sqlx::query!(
            "SELECT balance, frozen, version FROM wallets WHERE user_id = $1 FOR UPDATE",
            user_id
        )
        .fetch_optional(&mut *tx)
        .await
        .context("Failed to lock wallet")?;

        let Some(wallet) = wallet else {
            return Err(WalletError::NotFound.into());
        };

        // 检查可用余额
        if wallet.balance - wallet.frozen < amount {
            return Err(WalletError::InsufficientBalance.into());
        }

        let updated = sqlx::query!(
            r#"
            UPDATE wallets
            SET frozen = frozen + $1,
                version = version + 1,
                updated_at = NOW()
            WHERE user_id = $2 AND version = $3
            "#,
            amount,
            user_id,
            wallet.version
        )
        .execute(&mut *tx)
        .await
        .context("Failed to freeze points")?;

        if updated.rows_affected() == 0 {
            return Err(WalletError::VersionConflict.into());
        }

        tx.commit().await?;
        Ok(())
    }

    /// 解冻积分
    pub async fn unfreeze(
        &self,
        user_id: &Uuid,
        amount: i64,
        expected_version: i32,
    ) -> Result<()> {
        let mut tx = self.pool.begin().await?;

        let wallet = sqlx::query!(
            "SELECT frozen, version FROM wallets WHERE user_id = $1 FOR UPDATE",
            user_id
        )
        .fetch_optional(&mut *tx)
        .await
        .context("Failed to lock wallet")?;

        let Some(wallet) = wallet else {
            return Err(WalletError::NotFound.into());
        };

        if wallet.frozen < amount {
            return Err(WalletError::InsufficientBalance.into());
        }

        let updated = sqlx::query!(
            r#"
            UPDATE wallets
            SET frozen = frozen - $1,
                version = version + 1,
                updated_at = NOW()
            WHERE user_id = $2 AND version = $3
            "#,
            amount,
            user_id,
            wallet.version
        )
        .execute(&mut *tx)
        .await
        .context("Failed to unfreeze points")?;

        if updated.rows_affected() == 0 {
            return Err(WalletError::VersionConflict.into());
        }

        tx.commit().await?;
        Ok(())
    }
}
