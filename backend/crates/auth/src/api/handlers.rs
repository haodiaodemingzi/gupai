//! API处理器

use axum::{extract::{State, Json}, response::IntoResponse};
use serde::{Deserialize, Serialize};
use rand::Rng;
use crate::auth::{JwtConfig, SmsCodeService, TokenPair, UserInfo, LoginResponse, GuestLoginResponse, generate_tokens, verify_token};

#[derive(Debug, Deserialize)]
pub struct LoginRequest {
    pub phone: String,
    pub code: String,
    pub device_fp: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct GuestLoginRequest {
    pub device_fp: String,
}

#[derive(Debug, Deserialize)]
pub struct RefreshRequest {
    pub refresh_token: String,
}

#[derive(Debug, Deserialize)]
pub struct SendSmsRequest {
    pub phone: String,
}

#[derive(Debug, Deserialize)]
pub struct VerifySmsRequest {
    pub phone: String,
    pub code: String,
}

#[derive(Clone)]
pub struct AppState {
    pub jwt_config: JwtConfig,
    pub sms_service: SmsCodeService,
}

pub async fn send_sms_code(
    State(state): State<AppState>,
    Json(request): Json<SendSmsRequest>,
) -> Result<impl IntoResponse, axum::http::StatusCode> {
    // 验证手机号格式
    if !is_valid_phone(&request.phone) {
        return Err(axum::http::StatusCode::BAD_REQUEST);
    }

    // 生成并发送验证码
    state.sms_service.generate_code(&request.phone).await
        .map_err(|_| axum::http::StatusCode::INTERNAL_SERVER_ERROR)?;

    Ok(axum::response::Json(serde_json::json!({
        "success": true,
        "message": "SMS code sent"
    })))
}

pub async fn verify_sms_code(
    State(state): State<AppState>,
    Json(request): Json<VerifySmsRequest>,
) -> Result<impl IntoResponse, axum::http::StatusCode> {
    let is_valid = state.sms_service.verify_code(&request.phone, &request.code)
        .await
        .map_err(|_| axum::http::StatusCode::INTERNAL_SERVER_ERROR)?;

    if !is_valid {
        return Err(axum::http::StatusCode::BAD_REQUEST);
    }

    Ok(axum::response::Json(serde_json::json!({
        "success": true,
        "message": "SMS code verified"
    })))
}

pub async fn login(
    State(state): State<AppState>,
    Json(request): Json<LoginRequest>,
) -> Result<impl IntoResponse, axum::http::StatusCode> {
    // 验证手机号格式
    if !is_valid_phone(&request.phone) {
        return Err(axum::http::StatusCode::BAD_REQUEST);
    }

    // 验证验证码
    let is_valid = state.sms_service.verify_code(&request.phone, &request.code)
        .await
        .map_err(|_| axum::http::StatusCode::INTERNAL_SERVER_ERROR)?;

    if !is_valid {
        return Err(axum::http::StatusCode::BAD_REQUEST);
    }

    // TODO: 查找或创建用户
    let user_id = uuid::Uuid::new_v4();
    let nickname = format!("用户{}", &request.phone[7..]);

    let tokens = generate_tokens(&state.jwt_config, user_id, &request.phone)
        .map_err(|_| axum::http::StatusCode::INTERNAL_SERVER_ERROR)?;

    let response = LoginResponse {
        user: UserInfo {
            id: user_id,
            phone: request.phone.clone(),
            nickname,
            avatar_url: None,
        },
        tokens,
    };

    Ok(axum::response::Json(response))
}

pub async fn guest_login(
    State(state): State<AppState>,
    Json(request): Json<GuestLoginRequest>,
) -> Result<impl IntoResponse, axum::http::StatusCode> {
    // 生成临时用户ID
    let user_id = uuid::Uuid::new_v4();
    let phone = format!("guest_{}", user_id);
    let nickname = format!("游客_{}", rand::thread_rng().gen_range(1000..9999));

    // TODO: 创建游客用户记录

    // 生成Token
    let tokens = generate_tokens(&state.jwt_config, user_id, &phone)
        .map_err(|_| axum::http::StatusCode::INTERNAL_SERVER_ERROR)?;

    let response = GuestLoginResponse {
        user_id,
        nickname,
        tokens,
    };

    Ok(axum::response::Json(response))
}

pub async fn refresh_token(
    State(state): State<AppState>,
    Json(request): Json<RefreshRequest>,
) -> Result<impl IntoResponse, axum::http::StatusCode> {
    // 验证refresh token
    let payload = verify_token(&state.jwt_config, &request.refresh_token)
        .map_err(|_| axum::http::StatusCode::UNAUTHORIZED)?;

    // 确保是refresh token
    if payload.token_type != "refresh" {
        return Err(axum::http::StatusCode::BAD_REQUEST);
    }

    // TODO: 获取用户信息
    let user_id = payload.sub;

    // 生成新的token对
    let tokens = generate_tokens(&state.jwt_config, user_id, &payload.phone)
        .map_err(|_| axum::http::StatusCode::INTERNAL_SERVER_ERROR)?;

    Ok(axum::response::Json(tokens))
}

fn is_valid_phone(phone: &str) -> bool {
    phone.len() == 11 && phone.starts_with('1')
}
