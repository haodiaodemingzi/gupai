//! 错误定义

use thiserror::Error;

/// AI错误类型
#[derive(Error, Debug)]
pub enum AIError {
    #[error("无法找到合适的出牌")]
    NoValidPlay,

    #[error("手牌为空")]
    EmptyHand,

    #[error("分析失败: {0}")]
    AnalysisFailed(String),

    #[error("其他错误: {0}")]
    Other(String),
}
