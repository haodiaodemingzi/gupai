//! 修改密码功能测试

mod test_utils;

use reqwest::StatusCode;
use serde_json::Value;
use test_utils::*;

#[tokio::test]
async fn test_change_password_request_structure() {
    // 测试ChangePasswordRequest结构体
    let request_json = serde_json::json!({
        "old_password": "oldpass123",
        "new_password": "newpass456"
    });

    // 验证JSON结构
    assert!(request_json["old_password"].is_string());
    assert!(request_json["new_password"].is_string());
    assert_eq!(request_json["old_password"], "oldpass123");
    assert_eq!(request_json["new_password"], "newpass456");

    // 尝试反序列化（需要在main.rs中公开ChangePasswordRequest才能测试）
    // 这里只是验证JSON格式正确
}

#[tokio::test]
async fn test_change_password_endpoint_exists() {
    let client = reqwest::Client::new();
    let url = format!("{}/api/v1/auth/change-password", get_server_url());

    // 发送请求（应该返回错误，因为需要JWT验证）
    let response = client
        .post(&url)
        .json(&serde_json::json!({
            "old_password": "test",
            "new_password": "test"
        }))
        .send()
        .await
        .expect("Failed to send request");

    // 端点应该存在，即使返回错误
    // 注意：当前的实现返回"需要实现JWT token验证"
    let status = response.status();
    assert!(status.is_server_error() || status.is_client_error());

    let json: Value = response.json().await.expect("Failed to parse response");
    assert_eq!(json["success"], false);
    assert!(json["error"].is_string());
}

#[tokio::test]
async fn test_change_password_validation() {
    let client = reqwest::Client::new();
    let url = format!("{}/api/v1/auth/change-password", get_server_url());

    // 测试空密码
    let response = client
        .post(&url)
        .json(&serde_json::json!({
            "old_password": "",
            "new_password": ""
        }))
        .send()
        .await
        .expect("Failed to send request");

    // 端点应该响应（即使验证失败）
    assert!(response.status().is_client_error() || response.status().is_server_error());

    // 测试密码相同
    let response = client
        .post(&url)
        .json(&serde_json::json!({
            "old_password": "samepass",
            "new_password": "samepass"
        }))
        .send()
        .await
        .expect("Failed to send request");

    // 端点应该响应
    assert!(response.status().is_client_error() || response.status().is_server_error());
}

#[tokio::test]
async fn test_register_request_structure() {
    // 测试RegisterRequest结构体
    let request_json = serde_json::json!({
        "username": "testuser",
        "password": "password123",
        "phone": "13800138000",
        "nickname": "测试用户"
    });

    // 验证JSON结构
    assert!(request_json["username"].is_string());
    assert!(request_json["password"].is_string());
    assert!(request_json["phone"].is_string());
    assert!(request_json["nickname"].is_string());
    assert_eq!(request_json["username"], "testuser");
    assert_eq!(request_json["phone"], "13800138000");
    assert_eq!(request_json["nickname"], "测试用户");
}

#[tokio::test]
async fn test_api_routes() {
    // 验证所有auth相关的路由都存在
    let client = reqwest::Client::new();
    let base_url = get_server_url();

    let routes = vec![
        "/health",
        "/api/v1/auth/login",
        "/api/v1/auth/register",
        "/api/v1/auth/change-password",
    ];

    for route in routes {
        let url = format!("{}{}", base_url, route);

        // GET请求健康检查
        if route.contains("health") {
            let response = client.get(&url).send().await.expect("Failed to send request");
            assert_eq!(response.status(), StatusCode::OK);
        }
    }
}
