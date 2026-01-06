//! 数据库连接测试
//!
//! 运行: cargo run --example test_db_connection

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    println!("🔗 测试数据库连接...");
    println!();

    // 加载环境变量
    dotenvy::dotenv().ok();

    // 获取数据库URL
    let database_url = std::env::var("DATABASE_URL")
        .unwrap_or_else(|_| "postgresql://myuser:mypassword@localhost:5432/mydatabase".to_string());

    println!("📍 数据库地址: {}", database_url);
    println!();

    // 创建连接池
    println!("⏳ 连接数据库...");
    let pool = sqlx::postgres::PgPoolOptions::new()
        .max_connections(5)
        .connect(&database_url)
        .await?;

    println!("✅ 数据库连接成功！");
    println!();

    // 测试查询
    println!("📊 测试查询...");

    // 检查表是否存在
    let tables: Vec<String> = sqlx::query_scalar(
        "SELECT table_name FROM information_schema.tables WHERE table_schema = 'public' ORDER BY table_name"
    )
    .fetch_all(&pool)
    .await?;

    println!("✅ 找到 {} 张表：", tables.len());
    for table in &tables {
        println!("   - {}", table);
    }
    println!();

    // 查询房间配置
    let room_count: i64 = sqlx::query_scalar("SELECT COUNT(*) FROM room_configs")
        .fetch_one(&pool)
        .await?;

    println!("🎮 房间配置数量: {}", room_count);

    // 查询用户数量
    let user_count: i64 = sqlx::query_scalar("SELECT COUNT(*) FROM users")
        .fetch_one(&pool)
        .await.unwrap_or(0);

    println!("👥 用户数量: {}", user_count);

    println!();
    println!("🎉 数据库测试完成！");

    Ok(())
}
