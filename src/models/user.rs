//! 用户数据模型

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use sqlx::FromRow;
use uuid::Uuid;

#[derive(Debug, Clone, FromRow, Serialize, Deserialize)]
pub struct User {
    pub id: Uuid,
    pub phone: String,
    pub nickname: String,
    pub avatar_url: Option<String>,
    pub status: i16,
    pub device_fp: Option<String>,
    pub last_login_at: Option<DateTime<Utc>>,
    pub created_at: DateTime<Utc>,
    pub updated_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct NewUser {
    pub phone: String,
    pub nickname: String,
    pub avatar_url: Option<String>,
    pub device_fp: Option<String>,
}

#[derive(Debug, Clone)]
pub struct UpdateUser {
    pub nickname: Option<String>,
    pub avatar_url: Option<String>,
    pub device_fp: Option<String>,
}

impl User {
    /// 检查用户是否被封禁
    pub fn is_banned(&self) -> bool {
        self.status == 1
    }

    /// 检查用户是否可以登录
    pub fn can_login(&self) -> bool {
        self.status == 0
    }
}
