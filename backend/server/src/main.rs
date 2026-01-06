//! 斗地主后端服务器 - 整合版
//!
//! 一个进程同时运行：
//! - HTTP API (端口3000)
//! - WebSocket (端口3001)

use axum::{
    extract::{Path, State, ws::{WebSocketUpgrade, WebSocket, Message}},
    response::{Json, IntoResponse},
    routing::{get, post},
    Router,
    Server,
};
use tower_http::cors::{Any, CorsLayer};

#[derive(Clone)]
pub struct AppState {
    pub jwt_secret: String,
}

#[tokio::main]
async fn main() -> anyhow::Result<()> {
    println!("🎮 启动斗地主后端服务...");

    let state = AppState {
        jwt_secret: "your-secret-key".to_string(),
    };

    // 启动HTTP服务器
    let http_handle = tokio::spawn({
        let state = state.clone();
        async move {
            let app = Router::new()
                .route("/", get(health))
                .route("/health", get(health))
                .route("/api/v1/auth/login", post(login))
                .layer(CorsLayer::new().allow_origin(Any))
                .with_state(state);

            let addr = "0.0.0.0:3000".parse().unwrap();
            println!("✅ HTTP API: http://localhost:3000");
            Server::bind(&addr).serve(app.into_make_service()).await?;
            Ok::<(), anyhow::Error>(())
        }
    });

    // 启动WebSocket服务器
    let ws_handle = tokio::spawn(async move {
        let app = Router::new()
            .route("/ws/:user_id", get(ws_handler))
            .layer(CorsLayer::new().allow_origin(Any))
            .with_state(state);

        let addr = "0.0.0.0:3001".parse().unwrap();
        println!("✅ WebSocket: ws://localhost:3001");
        Server::bind(&addr).serve(app.into_make_service()).await?;
        Ok::<(), anyhow::Error>(())
    });

    println!();
    println!("🎉 所有服务已启动！");
    println!("📍 API: http://localhost:3000");
    println!("📍 WebSocket: ws://localhost:3001");
    println!();
    println!("按 Ctrl+C 停止");

    tokio::select! {
        _ = http_handle => {},
        _ = ws_handle => {},
    }

    Ok(())
}

async fn health() -> impl IntoResponse {
    Json(serde_json::json!({
        "status": "ok",
        "service": "doudizhu-backend"
    }))
}

async fn ws_handler(
    Path(user_id): Path<String>,
    ws: WebSocketUpgrade,
    State(_state): State<AppState>,
) -> impl IntoResponse {
    ws.on_upgrade(move |socket| handle_ws(socket, user_id))
}

async fn handle_ws(
    mut socket: WebSocket,
    user_id: String,
) {
    println!("✅ 用户 {} 已连接", user_id);

    let _ = socket.send(Message::Text(
        serde_json::json!({"type": "Connected", "user_id": user_id}).to_string()
    )).await;

    while let Some(Ok(msg)) = socket.recv().await {
        match msg {
            Message::Text(text) => {
                println!("收到消息: {}", text);

                if text.contains("Ping") {
                    let _ = socket.send(Message::Text(
                        serde_json::json!({"type": "Pong"}).to_string()
                    )).await;
                }
            }
            Message::Close(_) => {
                break;
            }
            _ => {}
        }
    }

    println!("❌ 用户 {} 已断开", user_id);
}

async fn login(
    Json(payload): Json<serde_json::Value>,
) -> impl IntoResponse {
    Json(serde_json::json!({
        "success": true,
        "data": {
            "user_id": uuid::Uuid::new_v4(),
            "phone": payload["phone"],
            "access_token": "test_token",
            "refresh_token": "test_refresh"
        }
    }))
}
