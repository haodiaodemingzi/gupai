//! 鉴权模块

pub mod jwt;
pub mod sms_code;
pub mod password;

pub use jwt::*;
pub use sms_code::*;
pub use password::*;

use serde::{Deserialize, Serialize};
use uuid::Uuid;

#[derive(Debug, Serialize, Deserialize)]
pub struct UserInfo {
    pub id: Uuid,
    pub phone: String,
    pub nickname: String,
    pub avatar_url: Option<String>,
}

#[derive(Debug, Serialize, Deserialize)]
pub struct LoginResponse {
    pub user: UserInfo,
    pub tokens: TokenPair,
}

#[derive(Debug, Serialize, Deserialize)]
pub struct GuestLoginResponse {
    pub user_id: Uuid,
    pub nickname: String,
    pub tokens: TokenPair,
}
