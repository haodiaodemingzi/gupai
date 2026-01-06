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
use sqlx::PgPool;
use doudizhu_auth::{JwtConfig, UserInfo, LoginResponse, generate_tokens, verify_password};

#[derive(Clone)]
pub struct AppState {
    pub db: PgPool,
    pub jwt_config: JwtConfig,
}

#[derive(Debug, serde::Deserialize)]
pub struct LoginRequest {
    pub username: String,
    pub password: String,
}

#[tokio::main]
async fn main() -> anyhow::Result<()> {
    println!("🎮 启动斗地主后端服务...");

    // 从环境变量获取数据库URL
    let database_url = std::env::var("DATABASE_URL")
        .unwrap_or_else(|_| "postgres://myuser:mypassword@localhost:5432/mydatabase".to_string());

    // 创建数据库连接池
    let db = PgPool::connect(&database_url).await?;

    // 创建JWT配置
    let jwt_secret = std::env::var("JWT_SECRET")
        .unwrap_or_else(|_| "doudizhu-secret-key-change-in-production-2024".to_string());

    let jwt_config = JwtConfig::new(jwt_secret);

    let state = AppState {
        db,
        jwt_config,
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
    State(state): State<AppState>,
    Json(request): Json<LoginRequest>,
) -> Result<Json<LoginResponse>, Json<serde_json::Value>> {
    // 查询用户
    let result = sqlx::query!(
        r#"
        SELECT id, username, password_hash, phone, nickname, avatar_url
        FROM users
        WHERE username = $1 AND status = 0
        "#,
        request.username
    )
    .fetch_optional(&state.db)
    .await;

    let user = match result {
        Ok(Some(user)) => user,
        Ok(None) => {
            return Err(Json(serde_json::json!({
                "success": false,
                "error": "用户不存在"
            })));
        }
        Err(_) => {
            return Err(Json(serde_json::json!({
                "success": false,
                "error": "服务器错误"
            })));
        }
    };

    // 验证密码
    let password_hash = user.password_hash.as_ref().ok_or_else(|| {
        Json(serde_json::json!({
            "success": false,
            "error": "密码未设置"
        }))
    })?;

    let password_valid = match verify_password(&request.password, password_hash) {
        Ok(valid) => valid,
        Err(_) => {
            return Err(Json(serde_json::json!({
                "success": false,
                "error": "服务器错误"
            })));
        }
    };

    if !password_valid {
        return Err(Json(serde_json::json!({
            "success": false,
            "error": "密码错误"
        })));
    }

    // 生成Token
    let tokens = match generate_tokens(&state.jwt_config, user.id, &user.phone) {
        Ok(tokens) => tokens,
        Err(_) => {
            return Err(Json(serde_json::json!({
                "success": false,
                "error": "服务器错误"
            })));
        }
    };

    // 更新最后登录时间
    let _ = sqlx::query!(
        "UPDATE users SET last_login_at = NOW() WHERE id = $1",
        user.id
    )
    .execute(&state.db)
    .await;

    let response = LoginResponse {
        user: UserInfo {
            id: user.id,
            phone: user.phone,
            nickname: user.nickname,
            avatar_url: user.avatar_url,
        },
        tokens,
    };

    Ok(Json(response))
}
