//! JWT Token管理模块

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use uuid::Uuid;
use jsonwebtoken::{EncodingKey, DecodingKey, Algorithm, encode, decode, Header, Validation};

#[derive(Debug, Serialize, Deserialize)]
pub struct JwtPayload {
    pub sub: Uuid,           // 用户ID
    pub phone: String,        // 手机号
    pub token_type: String,   // "access" or "refresh"
    pub exp: i64,            // 过期时间
    pub iat: i64,            // 签发时间
}

#[derive(Debug, Serialize, Deserialize)]
pub struct TokenPair {
    pub access_token: String,
    pub refresh_token: String,
    pub expires_in: i64,
}

#[derive(Clone)]
pub struct JwtConfig {
    pub secret: String,
    pub issuer: String,
    pub audience: String,
    pub access_token_expire_minutes: i64,
    pub refresh_token_expire_days: i64,
}

impl JwtConfig {
    pub fn new(secret: String) -> Self {
        Self {
            secret,
            issuer: "doudizhu-backend".to_string(),
            audience: "doudizhu-clients".to_string(),
            access_token_expire_minutes: 30,
            refresh_token_expire_days: 7,
        }
    }
}

pub fn create_access_token(
    config: &JwtConfig,
    payload: &JwtPayload,
) -> Result<String, jsonwebtoken::errors::Error> {
    let header = Header::new(Algorithm::HS256);
    let encoding_key = EncodingKey::from_secret(config.secret.as_bytes());

    encode(&header, payload, &encoding_key)
}

pub fn verify_token(
    config: &JwtConfig,
    token: &str,
) -> Result<JwtPayload, jsonwebtoken::errors::Error> {
    let decoding_key = DecodingKey::from_secret(config.secret.as_bytes());
    let mut validation = Validation::new(Algorithm::HS256);
    validation.set_issuer(&[&config.issuer]);
    validation.set_audience(&[&config.audience]);

    decode::<JwtPayload>(token, &decoding_key, &validation).map(|data| data.claims)
}

pub fn generate_tokens(
    config: &JwtConfig,
    user_id: Uuid,
    phone: &str,
) -> Result<TokenPair, jsonwebtoken::errors::Error> {
    let now = Utc::now();

    let access_payload = JwtPayload {
        sub: user_id,
        phone: phone.to_string(),
        token_type: "access".to_string(),
        exp: (now + chrono::Duration::minutes(config.access_token_expire_minutes)).timestamp(),
        iat: now.timestamp(),
    };

    let refresh_payload = JwtPayload {
        sub: user_id,
        phone: phone.to_string(),
        token_type: "refresh".to_string(),
        exp: (now + chrono::Duration::days(config.refresh_token_expire_days)).timestamp(),
        iat: now.timestamp(),
    };

    let access_token = create_access_token(config, &access_payload)?;
    let refresh_token = create_access_token(config, &refresh_payload)?;

    Ok(TokenPair {
        access_token,
        refresh_token,
        expires_in: config.access_token_expire_minutes * 60,
    })
}
