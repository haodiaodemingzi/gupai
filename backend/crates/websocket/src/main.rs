//! 斗地主WebSocket网关主入口

use axum::{Router, extract::ws::WebSocket, extract::State};
use doudizhu_game::{GameManager, SettlementProcessor, ScoreService, RoomRulesService};
use std::net::SocketAddr;
use std::sync::{Arc, Mutex};
use tower_http::cors::{CorsLayer, Any};

use doudizhu_websocket::{WebSocketHandler, MessageRouter};

#[tokio::main]
async fn main() {
    // 初始化日志
    tracing_subscriber::fmt::init();

    // 创建游戏管理器
    let game_manager = Arc::new(Mutex::new(GameManager::new()));

    // 创建积分服务
    let score_service = ScoreService::new();
    let room_rules_service = RoomRulesService::new();

    // 创建结算处理器
    let settlement_processor = SettlementProcessor::new(score_service, room_rules_service);

    // 创建WebSocket处理器
    let ws_handler = WebSocketHandler::new();

    // 创建消息路由器
    let message_router = MessageRouter::new(game_manager, settlement_processor);

    // 创建路由 - 使用元组作为状态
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
    State((ws_handler, message_router)): State<(WebSocketHandler, MessageRouter)>,
    axum::extract::Path(user_id): axum::extract::Path<String>,
    ws: WebSocket,
) {
    ws_handler.handle_connection(user_id, ws, message_router).await;
}
