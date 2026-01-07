//! HTTP API集成测试

mod test_utils;

use reqwest::StatusCode;
use serde_json::Value;
use test_utils::*;

#[tokio::test]
async fn test_health_check() {
    let client = reqwest::Client::new();
    let url = format!("{}/health", get_server_url());

    let response = client
        .get(&url)
        .send()
        .await
        .expect("Failed to send request");

    assert_eq!(response.status(), StatusCode::OK);

    let json: Value = response.json().await.expect("Failed to parse JSON");
    assert_eq!(json["status"], "ok");
    assert_eq!(json["service"], "doudizhu-backend");
}

#[tokio::test]
async fn test_login_success() {
    let pool = create_test_pool().await;

    // 清理可能存在的测试数据
    let _ = cleanup_test_user(&pool, "test_login_user").await;

    // 创建测试用户
    let username = "test_login_user";
    let phone = "13800000001";
    let password = "password123";
    let _user_id = create_test_user(&pool, username, phone, password).await.expect("Failed to create test user");

    // 测试登录
    let client = reqwest::Client::new();
    let url = format!("{}/api/v1/auth/login", get_server_url());

    let response = client
        .post(&url)
        .json(&serde_json::json!({
            "username": username,
            "password": password
        }))
        .send()
        .await
        .expect("Failed to send login request");

    assert_eq!(response.status(), StatusCode::OK);

    let json: Value = response.json().await.expect("Failed to parse response");
    assert!(json["user"]["id"].is_string());
    assert_eq!(json["user"]["phone"], phone);
    assert!(json["tokens"]["access_token"].is_string());
    assert!(json["tokens"]["refresh_token"].is_string());
    assert!(json["tokens"]["expires_in"].is_number());

    // 清理
    cleanup_test_user(&pool, username).await.expect("Failed to cleanup");
}

#[tokio::test]
async fn test_login_user_not_found() {
    let client = reqwest::Client::new();
    let url = format!("{}/api/v1/auth/login", get_server_url());

    let response = client
        .post(&url)
        .json(&serde_json::json!({
            "username": "nonexistent_user",
            "password": "password123"
        }))
        .send()
        .await
        .expect("Failed to send login request");

    assert_eq!(response.status(), StatusCode::OK);

    let json: Value = response.json().await.expect("Failed to parse response");
    assert_eq!(json["success"], false);
    assert_eq!(json["error"], "用户不存在");
}

#[tokio::test]
async fn test_login_wrong_password() {
    let pool = create_test_pool().await;

    // 清理可能存在的测试数据
    let _ = cleanup_test_user(&pool, "test_wrong_password_user").await;

    // 创建测试用户
    let username = "test_wrong_password_user";
    let phone = "13800000002";
    let correct_password = "correct_password";
    let _user_id = create_test_user(&pool, username, phone, correct_password)
        .await
        .expect("Failed to create test user");

    // 使用错误密码登录
    let client = reqwest::Client::new();
    let url = format!("{}/api/v1/auth/login", get_server_url());

    let response = client
        .post(&url)
        .json(&serde_json::json!({
            "username": username,
            "password": "wrong_password"
        }))
        .send()
        .await
        .expect("Failed to send login request");

    assert_eq!(response.status(), StatusCode::OK);

    let json: Value = response.json().await.expect("Failed to parse response");
    assert_eq!(json["success"], false);
    assert_eq!(json["error"], "密码错误");

    // 清理
    cleanup_test_user(&pool, username).await.expect("Failed to cleanup");
}

#[tokio::test]
async fn test_root_endpoint() {
    let client = reqwest::Client::new();
    let url = get_server_url();

    let response = client
        .get(&url)
        .send()
        .await
        .expect("Failed to send request");

    assert_eq!(response.status(), StatusCode::OK);

    let json: Value = response.json().await.expect("Failed to parse JSON");
    assert_eq!(json["status"], "ok");
}

#[tokio::test]
async fn test_register_success() {
    let pool = create_test_pool().await;

    // 清理可能存在的测试数据
    let _ = cleanup_test_user(&pool, "test_register_user").await;

    // 测试注册
    let username = "test_register_user";
    let phone = "13800000003";
    let password = "password123";
    let nickname = "测试注册";

    let client = reqwest::Client::new();
    let url = format!("{}/api/v1/auth/register", get_server_url());

    let response = client
        .post(&url)
        .json(&serde_json::json!({
            "username": username,
            "password": password,
            "phone": phone,
            "nickname": nickname
        }))
        .send()
        .await
        .expect("Failed to send register request");

    assert_eq!(response.status(), StatusCode::OK);

    let json: Value = response.json().await.expect("Failed to parse response");
    assert!(json["user"]["id"].is_string());
    assert_eq!(json["user"]["phone"], phone);
    assert_eq!(json["user"]["nickname"], nickname);
    assert!(json["tokens"]["access_token"].is_string());
    assert!(json["tokens"]["refresh_token"].is_string());
    assert!(json["tokens"]["expires_in"].is_number());

    // 清理
    cleanup_test_user(&pool, username).await.expect("Failed to cleanup");
}

#[tokio::test]
async fn test_register_duplicate_username() {
    let pool = create_test_pool().await;

    // 清理并创建测试用户
    let username = "test_dup_username";
    let phone = "13800000004";
    let password = "password123";
    let _ = cleanup_test_user(&pool, username).await;
    let _user_id = create_test_user(&pool, username, phone, password)
        .await
        .expect("Failed to create test user");

    // 尝试用相同用户名注册
    let client = reqwest::Client::new();
    let url = format!("{}/api/v1/auth/register", get_server_url());

    let response = client
        .post(&url)
        .json(&serde_json::json!({
            "username": username,
            "password": "new_password",
            "phone": "13900000001",
            "nickname": "新昵称"
        }))
        .send()
        .await
        .expect("Failed to send register request");

    assert_eq!(response.status(), StatusCode::OK);

    let json: Value = response.json().await.expect("Failed to parse response");
    assert_eq!(json["success"], false);
    assert_eq!(json["error"], "用户名已存在");

    // 清理
    cleanup_test_user(&pool, username).await.expect("Failed to cleanup");
}

#[tokio::test]
async fn test_register_duplicate_phone() {
    let pool = create_test_pool().await;

    // 清理并创建测试用户
    let username = "test_dup_phone";
    let phone = "13800000005";
    let password = "password123";
    let _ = cleanup_test_user(&pool, username).await;
    let _user_id = create_test_user(&pool, username, phone, password)
        .await
        .expect("Failed to create test user");

    // 尝试用相同手机号注册
    let client = reqwest::Client::new();
    let url = format!("{}/api/v1/auth/register", get_server_url());

    let response = client
        .post(&url)
        .json(&serde_json::json!({
            "username": "new_username",
            "password": "new_password",
            "phone": phone,
            "nickname": "新昵称"
        }))
        .send()
        .await
        .expect("Failed to send register request");

    assert_eq!(response.status(), StatusCode::OK);

    let json: Value = response.json().await.expect("Failed to parse response");
    assert_eq!(json["success"], false);
    assert_eq!(json["error"], "手机号已注册");

    // 清理
    cleanup_test_user(&pool, username).await.expect("Failed to cleanup");
}

#[tokio::test]
async fn test_register_and_auto_login() {
    let pool = create_test_pool().await;

    // 清理可能存在的测试数据
    let _ = cleanup_test_user(&pool, "test_auto_login").await;

    // 测试注册（应该自动登录）
    let username = "test_auto_login";
    let phone = "13800000006";
    let password = "password123";
    let nickname = "自动登录测试";

    let client = reqwest::Client::new();
    let url = format!("{}/api/v1/auth/register", get_server_url());

    let response = client
        .post(&url)
        .json(&serde_json::json!({
            "username": username,
            "password": password,
            "phone": phone,
            "nickname": nickname
        }))
        .send()
        .await
        .expect("Failed to send register request");

    assert_eq!(response.status(), StatusCode::OK);

    let json: Value = response.json().await.expect("Failed to parse response");

    // 验证返回了token
    assert!(json["tokens"]["access_token"].is_string());
    assert!(json["tokens"]["refresh_token"].is_string());

    // 清理
    cleanup_test_user(&pool, username).await.expect("Failed to cleanup");
}
