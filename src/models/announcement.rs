//! 公告数据模型

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use sqlx::FromRow;
use uuid::Uuid;

#[derive(Debug, Clone, FromRow, Serialize, Deserialize)]
pub struct Announcement {
    pub id: i32,
    pub title: String,
    pub content: String,
    pub priority: i32,
    pub start_at: Option<DateTime<Utc>>,
    pub end_at: Option<DateTime<Utc>>,
    pub created_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct NewAnnouncement {
    pub title: String,
    pub content: String,
    pub priority: i32,
    pub start_at: Option<DateTime<Utc>>,
    pub end_at: Option<DateTime<Utc>>,
}

impl Announcement {
    /// 检查公告是否在有效期内
    pub fn is_valid(&self) -> bool {
        let now = Utc::now();

        if let Some(start) = self.start_at {
            if now < start {
                return false;
            }
        }

        if let Some(end) = self.end_at {
            if now > end {
                return false;
            }
        }

        true
    }

    /// 检查公告是否已过期
    pub fn is_expired(&self) -> bool {
        if let Some(end) = self.end_at {
            return Utc::now() > end;
        }
        false
    }
}
