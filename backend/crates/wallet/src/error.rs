//! 错误定义

use thiserror::Error;

/// 钱包错误类型
#[derive(Error, Debug)]
pub enum WalletError {
    #[error("数据库错误: {0}")]
    Database(String),

    #[error("余额不足")]
    InsufficientBalance,

    #[error("金额必须为正数")]
    InvalidAmount,

    #[error("钱包不存在: {0}")]
    WalletNotFound(String),

    #[error("其他错误: {0}")]
    Other(String),
}
