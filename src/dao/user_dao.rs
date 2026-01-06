//! 用户数据访问对象

use sqlx::{PgPool, Row};
use uuid::Uuid;
use crate::models::{User, NewUser, UpdateUser};
use anyhow::{Result, Context};

/// 用户数据访问对象
pub struct UserDao {
    pool: PgPool,
}

impl UserDao {
    /// 创建新的UserDao
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    /// 创建用户
    pub async fn create(&self, new_user: &NewUser) -> Result<User> {
        let user = sqlx::query_as!(
            User,
            r#"
            INSERT INTO users (phone, nickname, avatar_url, device_fp)
            VALUES ($1, $2, $3, $4)
            RETURNING *
            "#,
            new_user.phone,
            new_user.nickname,
            new_user.avatar_url,
            new_user.device_fp
        )
        .fetch_one(&self.pool)
        .await
        .context("Failed to create user")?;

        Ok(user)
    }

    /// 通过手机号查找用户
    pub async fn find_by_phone(&self, phone: &str) -> Result<Option<User>> {
        let user = sqlx::query_as!(
            User,
            "SELECT * FROM users WHERE phone = $1",
            phone
        )
        .fetch_optional(&self.pool)
        .await
        .context("Failed to find user by phone")?;

        Ok(user)
    }

    /// 通过ID查找用户
    pub async fn find_by_id(&self, id: &Uuid) -> Result<Option<User>> {
        let user = sqlx::query_as!(
            User,
            "SELECT * FROM users WHERE id = $1",
            id
        )
        .fetch_optional(&self.pool)
        .await
        .context("Failed to find user by id")?;

        Ok(user)
    }

    /// 更新用户信息
    pub async fn update(&self, id: &Uuid, update: &UpdateUser) -> Result<Option<User>> {
        let user = sqlx::query_as!(
            User,
            r#"
            UPDATE users
            SET nickname = COALESCE($1, nickname),
                avatar_url = COALESCE($2, avatar_url),
                device_fp = COALESCE($3, device_fp),
                updated_at = NOW()
            WHERE id = $4
            RETURNING *
            "#,
            update.nickname.as_deref(),
            update.avatar_url.as_deref(),
            update.device_fp.as_deref(),
            id
        )
        .fetch_optional(&self.pool)
        .await
        .context("Failed to update user")?;

        Ok(user)
    }

    /// 更新登录时间
    pub async fn update_login_time(&self, id: &Uuid) -> Result<()> {
        sqlx::query!(
            "UPDATE users SET last_login_at = NOW(), updated_at = NOW() WHERE id = $1",
            id
        )
        .execute(&self.pool)
        .await
        .context("Failed to update login time")?;

        Ok(())
    }

    /// 更新用户状态
    pub async fn update_status(&self, id: &Uuid, status: i16) -> Result<()> {
        sqlx::query!(
            "UPDATE users SET status = $1, updated_at = NOW() WHERE id = $2",
            status,
            id
        )
        .execute(&self.pool)
        .await
        .context("Failed to update user status")?;

        Ok(())
    }

    /// 删除用户
    pub async fn delete(&self, id: &Uuid) -> Result<bool> {
        let result = sqlx::query!(
            "DELETE FROM users WHERE id = $1",
            id
        )
        .execute(&self.pool)
        .await
        .context("Failed to delete user")?;

        Ok(result.rows_affected() > 0)
    }

    /// 获取所有用户
    pub async fn get_all(&self, limit: i64, offset: i64) -> Result<Vec<User>> {
        let users = sqlx::query_as!(
            User,
            "SELECT * FROM users ORDER BY created_at DESC LIMIT $1 OFFSET $2",
            limit,
            offset
        )
        .fetch_all(&self.pool)
        .await
        .context("Failed to get all users")?;

        Ok(users)
    }

    /// 获取用户总数
    pub async fn count(&self) -> Result<i64> {
        let row = sqlx::query!("SELECT COUNT(*) as count FROM users")
            .fetch_one(&self.pool)
            .await
            .context("Failed to count users")?;

        Ok(row.get("count"))
    }
}
