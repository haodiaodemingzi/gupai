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
use doudizhu_auth::{JwtConfig, UserInfo, LoginResponse, generate_tokens, verify_password, hash_password};
use rand::Rng;
use uuid::Uuid;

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

#[derive(Debug, serde::Deserialize)]
pub struct RegisterRequest {
    pub username: String,
    pub password: String,
    pub phone: String,
    pub nickname: String,
}

#[derive(Debug, serde::Deserialize)]
pub struct ChangePasswordRequest {
    pub old_password: String,
    pub new_password: String,
}

#[derive(Debug, serde::Deserialize)]
pub struct CreateRoomRequest {
    pub name: String,
    pub config_id: i32,
}

#[derive(Debug, Clone, serde::Serialize)]
pub struct RoomResponse {
    pub id: String,
    pub room_code: String,
    pub name: String,
    pub host_id: String,
    pub config_id: i32,
    pub status: i32,
    pub max_players: i32,
    pub current_players: i32,
    pub created_at: String,
}

#[derive(Debug, serde::Serialize)]
pub struct RoomListResponse {
    pub rooms: Vec<RoomResponse>,
    pub total: i64,
}

#[tokio::main]
async fn main() -> anyhow::Result<()> {
    println!("🎮 启动斗地主后端服务...");

    // 从环境变量获取数据库URL
    let database_url = std::env::var("DATABASE_URL")
        .unwrap_or_else(|_| "postgres://myuser:mypassword@localhost:5432/postgres".to_string());

    // 创建数据库连接池
    let db = PgPool::connect(&database_url).await?;

    // 初始化数据库表
    println!("📦 初始化数据库表...");
    sqlx::query!(r#"
        CREATE TABLE IF NOT EXISTS rooms (
            id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
            room_code VARCHAR(6) UNIQUE NOT NULL,
            name VARCHAR(50) NOT NULL,
            host_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            config_id INT NOT NULL REFERENCES room_configs(id),
            status SMALLINT NOT NULL DEFAULT 0,
            max_players INT NOT NULL DEFAULT 3,
            current_players INT NOT NULL DEFAULT 0,
            created_at TIMESTAMPTZ DEFAULT NOW(),
            updated_at TIMESTAMPTZ DEFAULT NOW()
        )
    "#).execute(&db).await?;
    
    sqlx::query!(r#"
        CREATE INDEX IF NOT EXISTS idx_rooms_host_id ON rooms(host_id)
    "#).execute(&db).await?;
    
    sqlx::query!(r#"
        CREATE INDEX IF NOT EXISTS idx_rooms_status ON rooms(status)
    "#).execute(&db).await?;

    sqlx::query!(r#"
        CREATE TABLE IF NOT EXISTS room_players (
            id BIGSERIAL PRIMARY KEY,
            room_id UUID NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
            user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            seat_position INT NOT NULL,
            is_landlord BOOLEAN DEFAULT FALSE,
            joined_at TIMESTAMPTZ DEFAULT NOW(),
            UNIQUE(room_id, user_id),
            UNIQUE(room_id, seat_position)
        )
    "#).execute(&db).await?;

    println!("✅ 数据库表初始化完成");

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
                .route("/api/v1/auth/register", post(register))
                .route("/api/v1/auth/change-password", post(change_password))
                // 房间相关 API
                .route("/api/v1/rooms", post(create_room))
                .route("/api/v1/rooms", get(list_rooms))
                .route("/api/v1/rooms/:roomCode", get(get_room))
                .route("/api/v1/rooms/search", get(search_rooms))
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

async fn register(
    State(state): State<AppState>,
    Json(request): Json<RegisterRequest>,
) -> Result<Json<LoginResponse>, Json<serde_json::Value>> {
    // 检查用户名是否已存在
    let existing_user = sqlx::query!(
        "SELECT id FROM users WHERE username = $1",
        request.username
    )
    .fetch_optional(&state.db)
    .await;

    if existing_user.is_ok() && existing_user.unwrap().is_some() {
        return Err(Json(serde_json::json!({
            "success": false,
            "error": "用户名已存在"
        })));
    }

    // 检查手机号是否已存在
    let existing_phone = sqlx::query!(
        "SELECT id FROM users WHERE phone = $1",
        request.phone
    )
    .fetch_optional(&state.db)
    .await;

    if existing_phone.is_ok() && existing_phone.unwrap().is_some() {
        return Err(Json(serde_json::json!({
            "success": false,
            "error": "手机号已注册"
        })));
    }

    // 哈希密码
    let password_hash = match hash_password(&request.password) {
        Ok(hash) => hash,
        Err(_) => {
            return Err(Json(serde_json::json!({
                "success": false,
                "error": "服务器错误"
            })));
        }
    };

    // 插入新用户
    let user_id = match sqlx::query!(
        r#"
        INSERT INTO users (username, password_hash, phone, nickname, avatar_url, status)
        VALUES ($1, $2, $3, $4, NULL, 0)
        RETURNING id, phone, nickname, avatar_url
        "#,
        request.username,
        password_hash,
        request.phone,
        request.nickname
    )
    .fetch_one(&state.db)
    .await
    {
        Ok(user) => user,
        Err(e) => {
            eprintln!("插入用户失败: {:?}", e);
            return Err(Json(serde_json::json!({
                "success": false,
                "error": "注册失败，请稍后重试"
            })));
        }
    };

    // 生成Token
    let tokens = match generate_tokens(&state.jwt_config, user_id.id, &user_id.phone) {
        Ok(tokens) => tokens,
        Err(_) => {
            return Err(Json(serde_json::json!({
                "success": false,
                "error": "服务器错误"
            })));
        }
    };

    let response = LoginResponse {
        user: UserInfo {
            id: user_id.id,
            phone: user_id.phone,
            nickname: user_id.nickname,
            avatar_url: user_id.avatar_url,
        },
        tokens,
    };

    Ok(Json(response))
}

async fn change_password(
    State(_state): State<AppState>,
    Json(_request): Json<ChangePasswordRequest>,
) -> Result<Json<serde_json::Value>, Json<serde_json::Value>> {
    // 需要用户ID，这里暂时简化处理
    // 实际应该从token中解析user_id
    // 假设传递一个user_id参数

    // 注意：完整的实现应该从JWT token中提取user_id
    // 这里简化为从请求中直接接收user_id（需要修改ChangePasswordRequest）

    return Err(Json(serde_json::json!({
        "success": false,
        "error": "修改密码功能需要实现JWT token验证"
    })));
}

/// 生成6位房间码
fn generate_room_code() -> String {
    let mut rng = rand::thread_rng();
    let code: u32 = rng.gen_range(100000..999999);
    code.to_string()
}

/// 创建房间
async fn create_room(
    State(state): State<AppState>,
    Json(request): Json<CreateRoomRequest>,
) -> Result<Json<RoomResponse>, Json<serde_json::Value>> {
    // 验证配置是否存在
    let config = sqlx::query!(
        "SELECT id, name, base_score, max_multiplier FROM room_configs WHERE id = $1 AND status = 1",
        request.config_id
    )
    .fetch_optional(&state.db)
    .await
    .map_err(|e| {
        eprintln!("查询配置失败: {:?}", e);
        Json(serde_json::json!({"success": false, "error": "服务器错误"}))
    })?;

    if config.is_none() {
        return Err(Json(serde_json::json!({
            "success": false,
            "error": "房间配置不存在或已下线"
        })));
    }

    // 生成房间码
    let room_code = loop {
        let code = generate_room_code();
        let exists: Option<(i32,)> = sqlx::query_as(
            "SELECT 1 FROM rooms WHERE room_code = $1"
        )
        .bind(&code)
        .fetch_optional(&state.db)
        .await
        .map_err(|e| {
            eprintln!("检查房间码失败: {:?}", e);
            Json(serde_json::json!({"success": false, "error": "服务器错误"}))
        })?;

        if exists.is_none() {
            break code;
        }
    };

    // 创建房间
    let room_id = Uuid::new_v4();
    let now = chrono::Utc::now();
    let host_uuid = Uuid::parse_str("a3330756-ecde-42c6-b53e-829e789abc75")
        .unwrap_or_else(|_| Uuid::new_v4()); // TODO: 从token中获取实际用户ID

    sqlx::query(
        r#"
        INSERT INTO rooms (id, room_code, name, host_id, config_id, status, max_players, current_players, created_at, updated_at)
        VALUES ($1, $2, $3, $4, $5, 0, 3, 1, $6, $6)
        "#,
    )
    .bind(room_id)
    .bind(&room_code)
    .bind(&request.name)
    .bind(host_uuid)
    .bind(request.config_id)
    .bind(now)
    .execute(&state.db)
    .await
    .map_err(|e| {
        eprintln!("创建房间失败: {:?}", e);
        Json(serde_json::json!({"success": false, "error": "创建房间失败"}))
    })?;

    let response = RoomResponse {
        id: room_id.to_string(),
        room_code,
        name: request.name,
        host_id: host_uuid.to_string(),
        config_id: request.config_id,
        status: 0,
        max_players: 3,
        current_players: 1,
        created_at: now.to_rfc3339(),
    };

    Ok(Json(response))
}

/// 通过房间号获取房间
async fn get_room(
    Path(room_code): Path<String>,
    State(state): State<AppState>,
) -> Result<Json<RoomResponse>, Json<serde_json::Value>> {
    if room_code.len() != 6 || !room_code.chars().all(|c| c.is_ascii_digit()) {
        return Err(Json(serde_json::json!({
            "success": false,
            "error": "房间号格式错误"
        })));
    }

    #[derive(sqlx::FromRow)]
    struct RoomRow {
        id: Uuid,
        room_code: String,
        name: String,
        host_id: Uuid,
        config_id: i32,
        status: i16,
        max_players: i32,
        current_players: i32,
        created_at: chrono::DateTime<chrono::Utc>,
    }

    let room: Option<RoomRow> = sqlx::query_as(
        r#"
        SELECT id, room_code, name, host_id, config_id, status,
               max_players, current_players, created_at
        FROM rooms
        WHERE room_code = $1
        "#
    )
    .bind(&room_code)
    .fetch_optional(&state.db)
    .await
    .map_err(|e| {
        eprintln!("查询房间失败: {:?}", e);
        Json(serde_json::json!({"success": false, "error": "服务器错误"}))
    })?;

    match room {
        Some(r) => Ok(Json(RoomResponse {
            id: r.id.to_string(),
            room_code: r.room_code,
            name: r.name,
            host_id: r.host_id.to_string(),
            config_id: r.config_id,
            status: r.status as i32,
            max_players: r.max_players,
            current_players: r.current_players,
            created_at: r.created_at.to_rfc3339(),
        })),
        None => Err(Json(serde_json::json!({
            "success": false,
            "error": "房间不存在"
        }))),
    }
}

/// 获取房间列表
async fn list_rooms(
    State(state): State<AppState>,
) -> Result<Json<RoomListResponse>, Json<serde_json::Value>> {
    #[derive(sqlx::FromRow)]
    struct RoomRow {
        id: Uuid,
        room_code: String,
        name: String,
        host_id: Uuid,
        config_id: i32,
        status: i16,
        max_players: i32,
        current_players: i32,
        created_at: chrono::DateTime<chrono::Utc>,
    }

    let rooms: Vec<RoomRow> = sqlx::query_as(
        r#"
        SELECT id, room_code, name, host_id, config_id, status,
               max_players, current_players, created_at
        FROM rooms
        WHERE status = 0
        ORDER BY created_at DESC
        LIMIT 50
        "#
    )
    .fetch_all(&state.db)
    .await
    .map_err(|e| {
        eprintln!("查询房间列表失败: {:?}", e);
        Json(serde_json::json!({"success": false, "error": "服务器错误"}))
    })?;

    let rooms_response: Vec<RoomResponse> = rooms
        .into_iter()
        .map(|r| RoomResponse {
            id: r.id.to_string(),
            room_code: r.room_code,
            name: r.name,
            host_id: r.host_id.to_string(),
            config_id: r.config_id,
            status: r.status as i32,
            max_players: r.max_players,
            current_players: r.current_players,
            created_at: r.created_at.to_rfc3339(),
        })
        .collect();

    let total = rooms_response.len() as i64;
    Ok(Json(RoomListResponse {
        rooms: rooms_response,
        total,
    }))
}

/// 搜索房间
async fn search_rooms(
    State(state): State<AppState>,
    axum::extract::Query(params): axum::extract::Query<std::collections::HashMap<String, String>>,
) -> Result<Json<RoomListResponse>, Json<serde_json::Value>> {
    let search = params.get("q").map(|s| s.as_str()).unwrap_or("");
    let status = params.get("status").and_then(|s| s.parse().ok()).unwrap_or(0);

    #[derive(sqlx::FromRow)]
    struct RoomRow {
        id: Uuid,
        room_code: String,
        name: String,
        host_id: Uuid,
        config_id: i32,
        status: i16,
        max_players: i32,
        current_players: i32,
        created_at: chrono::DateTime<chrono::Utc>,
    }

    let rooms: Vec<RoomRow> = if search.is_empty() {
        sqlx::query_as(
            r#"
            SELECT id, room_code, name, host_id, config_id, status,
                   max_players, current_players, created_at
            FROM rooms
            WHERE status = $1
            ORDER BY created_at DESC
            LIMIT 50
            "#
        )
        .bind(status)
        .fetch_all(&state.db)
        .await
        .map_err(|e| {
            eprintln!("搜索房间失败: {:?}", e);
            Json(serde_json::json!({"success": false, "error": "服务器错误"}))
        })?
    } else {
        sqlx::query_as(
            r#"
            SELECT id, room_code, name, host_id, config_id, status,
                   max_players, current_players, created_at
            FROM rooms
            WHERE status = $1 AND (name ILIKE $2 OR room_code ILIKE $2)
            ORDER BY created_at DESC
            LIMIT 50
            "#
        )
        .bind(status)
        .bind(format!("%{}%", search))
        .fetch_all(&state.db)
        .await
        .map_err(|e| {
            eprintln!("搜索房间失败: {:?}", e);
            Json(serde_json::json!({"success": false, "error": "服务器错误"}))
        })?
    };

    let rooms_response: Vec<RoomResponse> = rooms
        .into_iter()
        .map(|r| RoomResponse {
            id: r.id.to_string(),
            room_code: r.room_code,
            name: r.name,
            host_id: r.host_id.to_string(),
            config_id: r.config_id,
            status: r.status as i32,
            max_players: r.max_players,
            current_players: r.current_players,
            created_at: r.created_at.to_rfc3339(),
        })
        .collect();

    let total = rooms_response.len() as i64;
    Ok(Json(RoomListResponse {
        rooms: rooms_response,
        total,
    }))
}
