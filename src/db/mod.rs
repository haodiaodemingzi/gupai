//! 数据库连接管理

pub mod connection;

pub use connection::*;

/// 创建数据库连接池
pub async fn create_db_pool(database_url: &str) -> Result<sqlx::PgPool, sqlx::Error> {
    sqlx::postgres::PgPoolOptions::new()
        .max_connections(10)
        .connect(database_url)
        .await
}

/// 初始化数据库表
pub async fn init_database(pool: &sqlx::PgPool) -> Result<(), sqlx::Error> {
    // 创建用户表
    sqlx::query(r#"
        CREATE TABLE IF NOT EXISTS users (
            id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
            phone VARCHAR(20) UNIQUE NOT NULL,
            nickname VARCHAR(50) NOT NULL,
            avatar_url TEXT,
            status SMALLINT DEFAULT 0,
            device_fp TEXT,
            last_login_at TIMESTAMPTZ,
            created_at TIMESTAMPTZ DEFAULT NOW(),
            updated_at TIMESTAMPTZ DEFAULT NOW()
        )
    "#).execute(pool).await?;

    // 创建钱包表
    sqlx::query(r#"
        CREATE TABLE IF NOT EXISTS wallets (
            user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
            balance BIGINT NOT NULL DEFAULT 0,
            frozen BIGINT NOT NULL DEFAULT 0,
            version INT NOT NULL DEFAULT 0,
            updated_at TIMESTAMPTZ DEFAULT NOW()
        )
    "#).execute(pool).await?;

    // 创建钱包流水表
    sqlx::query(r#"
        CREATE TABLE IF NOT EXISTS wallet_ledgers (
            id BIGSERIAL PRIMARY KEY,
            user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            amount BIGINT NOT NULL,
            balance_after BIGINT NOT NULL,
            type VARCHAR(20) NOT NULL,
            order_id VARCHAR(64),
            room_id UUID,
            description TEXT,
            created_at TIMESTAMPTZ DEFAULT NOW()
        )
    "#).execute(pool).await?;

    // 创建房间配置表
    sqlx::query(r#"
        CREATE TABLE IF NOT EXISTS room_configs (
            id SERIAL PRIMARY KEY,
            name VARCHAR(50) NOT NULL,
            base_score INT NOT NULL,
            min_entry_score BIGINT NOT NULL,
            max_multiplier INT NOT NULL DEFAULT 16,
            timeout_seconds INT NOT NULL DEFAULT 30,
            status SMALLINT DEFAULT 1,
            created_at TIMESTAMPTZ DEFAULT NOW(),
            updated_at TIMESTAMPTZ DEFAULT NOW()
        )
    "#).execute(pool).await?;

    // 创建对局日志表
    sqlx::query(r#"
        CREATE TABLE IF NOT EXISTS game_logs (
            id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
            room_config_id INT NOT NULL REFERENCES room_configs(id),
            players UUID[] NOT NULL,
            winner_type SMALLINT NOT NULL,
            total_multiplier INT NOT NULL,
            bottom_cards SMALLINT[] NOT NULL,
            seed TEXT NOT NULL,
            replay_data_url TEXT,
            created_at TIMESTAMPTZ DEFAULT NOW()
        )
    "#).execute(pool).await?;

    // 创建公告表
    sqlx::query(r#"
        CREATE TABLE IF NOT EXISTS announcements (
            id SERIAL PRIMARY KEY,
            title VARCHAR(200) NOT NULL,
            content TEXT NOT NULL,
            priority INT DEFAULT 0,
            start_at TIMESTAMPTZ,
            end_at TIMESTAMPTZ,
            created_at TIMESTAMPTZ DEFAULT NOW()
        )
    "#).execute(pool).await?;

    // 创建审计日志表
    sqlx::query(r#"
        CREATE TABLE IF NOT EXISTS audit_logs (
            id BIGSERIAL PRIMARY KEY,
            actor UUID NOT NULL,
            action VARCHAR(50) NOT NULL,
            target UUID NOT NULL,
            delta BIGINT NOT NULL,
            metadata JSONB,
            created_at TIMESTAMPTZ DEFAULT NOW()
        )
    "#).execute(pool).await?;

    Ok(())
}
