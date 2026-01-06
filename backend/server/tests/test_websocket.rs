//! WebSocket集成测试

use tokio_tungstenite::{connect_async, tungstenite::Message};
use futures_util::{StreamExt, SinkExt};
use uuid::Uuid;

mod test_utils;
use test_utils::*;

#[tokio::test]
async fn test_websocket_connection() {
    let user_id = Uuid::new_v4().to_string();
    let ws_url = get_ws_url(&user_id);

    let (ws_stream, _) = connect_async(&ws_url)
        .await
        .expect("Failed to connect to WebSocket");

    let mut ws_stream = ws_stream;

    // 接收连接成功消息
    if let Some(Ok(msg)) = ws_stream.next().await {
        if let Message::Text(text) = msg {
            let json: serde_json::Value = serde_json::from_str(&text).expect("Failed to parse JSON");
            assert_eq!(json["type"], "Connected");
            assert_eq!(json["user_id"], user_id);
        }
    } else {
        panic!("Did not receive connection message");
    }

    // 关闭连接
    ws_stream.close(None).await.ok();
}

#[tokio::test]
async fn test_websocket_ping_pong() {
    let user_id = Uuid::new_v4().to_string();
    let ws_url = get_ws_url(&user_id);

    let (ws_stream, _) = connect_async(&ws_url)
        .await
        .expect("Failed to connect to WebSocket");

    let mut ws_stream = ws_stream;

    // 接收连接成功消息
    if let Some(Ok(msg)) = ws_stream.next().await {
        if let Message::Text(_) = msg {
            // 忽略连接消息
        }
    }

    // 发送Ping
    ws_stream
        .send(Message::Text(r#"{"type": "Ping"}"#.to_string()))
        .await
        .expect("Failed to send ping");

    // 接收Pong响应
    if let Some(Ok(msg)) = ws_stream.next().await {
        if let Message::Text(text) = msg {
            let json: serde_json::Value = serde_json::from_str(&text).expect("Failed to parse JSON");
            assert_eq!(json["type"], "Pong");
        }
    } else {
        panic!("Did not receive pong response");
    }

    // 关闭连接
    ws_stream.close(None).await.ok();
}

#[tokio::test]
async fn test_websocket_multiple_connections() {
    let user_id1 = Uuid::new_v4().to_string();
    let user_id2 = Uuid::new_v4().to_string();

    let ws_url1 = get_ws_url(&user_id1);
    let ws_url2 = get_ws_url(&user_id2);

    // 连接第一个用户
    let (ws_stream1, _) = connect_async(&ws_url1)
        .await
        .expect("Failed to connect to WebSocket");
    let mut ws_stream1 = ws_stream1;

    // 连接第二个用户
    let (ws_stream2, _) = connect_async(&ws_url2)
        .await
        .expect("Failed to connect to WebSocket");
    let mut ws_stream2 = ws_stream2;

    // 接收第一个用户的连接消息
    if let Some(Ok(msg)) = ws_stream1.next().await {
        if let Message::Text(text) = msg {
            let json: serde_json::Value = serde_json::from_str(&text).expect("Failed to parse JSON");
            assert_eq!(json["user_id"], user_id1);
        }
    }

    // 接收第二个用户的连接消息
    if let Some(Ok(msg)) = ws_stream2.next().await {
        if let Message::Text(text) = msg {
            let json: serde_json::Value = serde_json::from_str(&text).expect("Failed to parse JSON");
            assert_eq!(json["user_id"], user_id2);
        }
    }

    // 关闭两个连接
    ws_stream1.close(None).await.ok();
    ws_stream2.close(None).await.ok();
}

#[tokio::test]
async fn test_websocket_message_send() {
    let user_id = Uuid::new_v4().to_string();
    let ws_url = get_ws_url(&user_id);

    let (ws_stream, _) = connect_async(&ws_url)
        .await
        .expect("Failed to connect to WebSocket");

    let mut ws_stream = ws_stream;

    // 接收连接成功消息
    if let Some(Ok(msg)) = ws_stream.next().await {
        if let Message::Text(_) = msg {
            // 忽略连接消息
        }
    }

    // 发送自定义消息
    ws_stream
        .send(Message::Text(
            serde_json::json!({
                "type": "TestMessage",
                "data": "hello"
            }).to_string()
        ))
        .await
        .expect("Failed to send message");

    // 关闭连接
    ws_stream.close(None).await.ok();
}
