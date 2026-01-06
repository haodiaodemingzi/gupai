//! 测试辅助模块

use sqlx::PgPool;
use doudizhu_auth::hash_password;

/// 测试数据库URL
pub fn get_test_db_url() -> String {
    std::env::var("TEST_DATABASE_URL")
        .unwrap_or_else(|_| "postgres://myuser:mypassword@localhost:5432/mydatabase".to_string())
}

/// 创建数据库连接池
pub async fn create_test_pool() -> PgPool {
    let database_url = get_test_db_url();
    PgPool::connect(&database_url).await.expect("Failed to connect to database")
}

/// 创建测试用户
pub async fn create_test_user(pool: &PgPool, username: &str, phone: &str, password: &str) -> Result<uuid::Uuid, sqlx::Error> {
    let password_hash = hash_password(password).expect("Failed to hash password");

    let user_id = sqlx::query_scalar!(
        r#"
        INSERT INTO users (phone, username, password_hash, nickname)
        VALUES ($1, $2, $3, $4)
        RETURNING id
        "#,
        phone,
        username,
        password_hash,
        format!("测试用户{}", username)
    )
    .fetch_one(pool)
    .await?;

    Ok(user_id)
}

/// 清理测试数据
pub async fn cleanup_test_user(pool: &PgPool, username: &str) -> Result<(), sqlx::Error> {
    sqlx::query!(
        "DELETE FROM users WHERE username = $1",
        username
    )
    .execute(pool)
    .await?;

    Ok(())
}

/// 获取测试服务器基础URL
pub fn get_server_url() -> String {
    std::env::var("TEST_SERVER_URL")
        .unwrap_or_else(|_| "http://localhost:3000".to_string())
}

/// 获取WebSocket服务器URL
pub fn get_ws_url(user_id: &str) -> String {
    let server_url = std::env::var("TEST_WS_SERVER_URL")
        .unwrap_or_else(|_| "ws://localhost:3001".to_string());
    format!("{}/ws/{}", server_url, user_id)
}
