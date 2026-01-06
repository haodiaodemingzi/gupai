//! 斗地主WebSocket网关主入口

use axum::{Router, extract::ws::WebSocket};
use std::net::SocketAddr;
use tower_http::cors::{CorsLayer, Any};

mod lib;

use crate::lib::{WebSocketHandler, MessageRouter};

#[tokio::main]
async fn main() {
    // 初始化日志
    tracing_subscriber::fmt::init();

    // 创建WebSocket处理器
    let ws_handler = WebSocketHandler::new();

    // 创建消息路由器
    let message_router = MessageRouter::new();

    // 创建路由
    let app = Router::new()
        .route("/ws/:user_id", axum::routing::get(websocket_handler))
        .layer(CorsLayer::new().allow_origin(Any))
        .with_state((ws_handler, message_router));

    // 启动服务器
    let addr = SocketAddr::from(([0, 0, 0, 0], 3001));
    println!("🚀 WebSocket网关启动在 ws://{}", addr);

    axum::Server::bind(&addr)
        .serve(app.into_make_service())
        .await
        .expect("服务器启动失败");
}

async fn websocket_handler(
    axum::extract::Path(user_id): axum::extract::Path<String>,
    ws: WebSocket,
    axum::extract::State((ws_handler, message_router)): axum::extract::State<(WebSocketHandler, MessageRouter)>,
) {
    ws_handler.handle_connection(user_id, ws, message_router).await;
}
