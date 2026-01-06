//! 鉴权路由

use axum::{Router, routing::{post, get}, extract::State};
use crate::api::handlers::{AppState, send_sms_code, verify_sms_code, login, guest_login, refresh_token};

pub fn create_auth_router() -> Router<AppState> {
    Router::new()
        .route("/auth/sms-code", post(send_sms_code))
        .route("/auth/verify-sms", post(verify_sms_code))
        .route("/auth/login", post(login))
        .route("/auth/guest-login", post(guest_login))
        .route("/auth/refresh", post(refresh_token))
}
