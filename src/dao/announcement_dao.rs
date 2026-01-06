//! 公告数据访问对象

use sqlx::{PgPool, Row};
use crate::models::{Announcement, NewAnnouncement};
use anyhow::{Result, Context};

pub struct AnnouncementDao {
    pool: PgPool,
}

impl AnnouncementDao {
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    /// 获取有效公告
    pub async fn get_active(&self) -> Result<Vec<Announcement>> {
        let announcements = sqlx::query_as!(
            Announcement,
            r#"
            SELECT * FROM announcements
            WHERE (start_at IS NULL OR start_at <= NOW())
              AND (end_at IS NULL OR end_at >= NOW())
            ORDER BY priority DESC, created_at DESC
            "#
        )
        .fetch_all(&self.pool)
        .await
        .context("Failed to get active announcements")?;

        Ok(announcements)
    }

    /// 创建公告
    pub async fn create(&self, announcement: &NewAnnouncement) -> Result<Announcement> {
        let created = sqlx::query_as!(
            Announcement,
            r#"
            INSERT INTO announcements (title, content, priority, start_at, end_at)
            VALUES ($1, $2, $3, $4, $5)
            RETURNING *
            "#,
            announcement.title,
            announcement.content,
            announcement.priority,
            announcement.start_at,
            announcement.end_at
        )
        .fetch_one(&self.pool)
        .await
        .context("Failed to create announcement")?;

        Ok(created)
    }

    /// 删除公告
    pub async fn delete(&self, id: i32) -> Result<bool> {
        let result = sqlx::query!("DELETE FROM announcements WHERE id = $1", id)
            .execute(&self.pool)
            .await
            .context("Failed to delete announcement")?;

        Ok(result.rows_affected() > 0)
    }
}
