//! 斗地主鉴权服务器主入口

use axum::{Router};
use std::net::SocketAddr;

use doudizhu_auth::{create_auth_router, JwtConfig, SmsCodeService, AppState};

#[tokio::main]
async fn main() {
    // 初始化JWT配置
    let jwt_config = JwtConfig::new(
        std::env::var("JWT_SECRET")
            .unwrap_or_else(|_| "default-secret-key".to_string())
    );

    // 初始化短信验证码服务
    let redis_url = std::env::var("REDIS_URL")
        .unwrap_or_else(|_| "redis://127.0.0.1:6379".to_string());

    let sms_service = SmsCodeService::new(&redis_url)
        .expect("Failed to create SMS service");

    // 创建应用状态
    let app_state = AppState {
        jwt_config,
        sms_service,
    };

    // 创建路由
    let app = Router::new()
        .nest("/api/v1", create_auth_router())
        .with_state(app_state);

    // 启动服务器
    let addr = SocketAddr::from(([0, 0, 0, 0], 3000));
    println!("🚀 鉴权服务器启动在 http://{}", addr);

    axum::Server::bind(&addr)
        .serve(app.into_make_service())
        .await
        .expect("服务器启动失败");
}
