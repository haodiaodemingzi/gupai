//! 数据库连接配置

use sqlx::postgres::PgPoolOptions;
use sqlx::{Pool, Postgres};
use std::env;

pub type DbPool = Pool<Postgres>;

/// 创建数据库连接池
pub async fn create_db_pool() -> Result<DbPool, sqlx::Error> {
    let database_url = env::var("DATABASE_URL")
        .unwrap_or_else(|_| "postgresql://myuser:mypassword@localhost:5432/mydatabase".to_string());

    PgPoolOptions::new()
        .max_connections(5)
        .connect(&database_url)
        .await
}

/// 初始化数据库表结构
pub async fn init_database(pool: &DbPool) -> Result<(), sqlx::Error> {
    // 读取并执行 init.sql
    let init_sql = include_str!("../db/init.sql");

    sqlx::query(init_sql)
        .execute(pool)
        .await?;

    println!("✅ 数据库表结构初始化完成");
    Ok(())
}
