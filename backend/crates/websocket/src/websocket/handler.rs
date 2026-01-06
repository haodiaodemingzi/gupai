//! WebSocket处理器

use axum::extract::ws::{WebSocket, WebSocketHandle};
use futures::stream::{SplitSink, SplitStream};
use futures::SinkExt;
use futures::StreamExt;
use serde_json;
use std::time::{Duration, Instant};
use tokio::sync::mpsc;
use tokio::time::interval;
use tracing::{info, warn, error};

use crate::message::{Message, Response, MessageHandler, MessageRouter};

/// WebSocket处理器
pub struct WebSocketHandler {
    /// 心跳超时时间（秒）
    heartbeat_timeout: u64,
}

impl WebSocketHandler {
    pub fn new() -> Self {
        Self {
            heartbeat_timeout: 30,
        }
    }

    /// 处理WebSocket连接
    pub async fn handle_connection(
        &self,
        user_id: String,
        websocket: WebSocket,
        message_router: MessageRouter,
    ) {
        info!("用户 {} 建立WebSocket连接", user_id);

        // 拆分WebSocket
        let (sender, receiver) = websocket.split();

        // 创建消息通道
        let (tx, mut rx) = mpsc::unbounded_channel::<String>();

        // 添加到连接管理器
        message_router.add_connection(user_id.clone(), tx);

        // 启动发送任务
        let send_task = tokio::spawn(async move {
            if let Err(e) = self.send_loop(user_id.clone(), sender, &mut rx).await {
                error!("发送任务出错: {}", e);
            }
            info!("用户 {} 发送任务结束", user_id);
        });

        // 启动接收任务
        let receive_task = tokio::spawn(async move {
            if let Err(e) = self.receive_loop(user_id, receiver, message_router).await {
                error!("接收任务出错: {}", e);
            }
            info!("用户 {} 接收任务结束", user_id);
        });

        // 等待任一任务结束
        tokio::select! {
            _ = send_task => {},
            _ = receive_task => {},
        }
    }

    /// 发送循环
    async fn send_loop(
        &self,
        user_id: String,
        mut sender: SplitSink<WebSocket, axum::extract::ws::Message>,
        rx: &mut mpsc::UnboundedReceiver<String>,
    ) -> Result<(), String> {
        loop {
            if let Some(message) = rx.recv().await {
                sender.send(axum::extract::ws::Message::Text(message))
                    .await
                    .map_err(|e| e.to_string())?;
            }
        }
    }

    /// 接收循环
    async fn receive_loop(
        &self,
        user_id: String,
        mut receiver: SplitStream<WebSocket>,
        message_router: MessageRouter,
    ) -> Result<(), String> {
        // 创建消息处理器
        let handler = MessageHandler::new(message_router.connections.lock().unwrap()
            .get(&user_id)
            .unwrap()
            .clone());

        // 启动心跳任务
        let heartbeat_task = tokio::spawn({
            let user_id = user_id.clone();
            let router = message_router.clone();
            async move {
                let mut interval = interval(Duration::from_secs(30));
                loop {
                    interval.tick().await;
                    router.get_connection_manager().update_heartbeat(&user_id);
                }
            }
        });

        // 处理消息
        while let Some(result) = receiver.next().await {
            match result {
                Ok(message) => {
                    if message.is_text() {
                        let text = message.into_text().unwrap();
                        if let Err(e) = self.handle_message(&user_id, &text, &message_router).await {
                            error!("处理消息出错: {}", e);
                            let _ = handler.send_error(format!("处理消息失败: {}", e)).await;
                        }
                    } else if message.is_close() {
                        info!("用户 {} 关闭连接", user_id);
                        break;
                    }
                }
                Err(e) => {
                    error!("WebSocket接收错误: {}", e);
                    break;
                }
            }
        }

        // 清理资源
        heartbeat_task.abort();
        message_router.remove_connection(&user_id);

        Ok(())
    }

    /// 处理消息
    async fn handle_message(
        &self,
        user_id: &str,
        text: &str,
        message_router: &MessageRouter,
    ) -> Result<(), String> {
        // 解析消息
        let message: Message = serde_json::from_str(text)
            .map_err(|e| format!("解析JSON失败: {}", e))?;

        // 获取连接管理器
        let conn_manager = message_router.get_connection_manager();

        // 更新心跳
        conn_manager.update_heartbeat(user_id);

        // 处理消息
        match message.clone() {
            Message::Ping => {
                let response = Response::success(());
                let json = serde_json::to_string(&response).map_err(|e| e.to_string())?;
                message_router.send_to_user(user_id, json)?;
            }
            Message::JoinRoom { room_id } => {
                message_router.join_room(user_id, &room_id);
                let response = Response::success(());
                let json = serde_json::to_string(&response).map_err(|e| e.to_string())?;
                message_router.send_to_user(user_id, json)?;
            }
            Message::LeaveRoom { .. } => {
                message_router.leave_room(user_id);
                let response = Response::success(());
                let json = serde_json::to_string(&response).map_err(|e| e.to_string())?;
                message_router.send_to_user(user_id, json)?;
            }
            _ => {
                // 其他消息类型可以在这里处理
                info!("处理消息: {:?}", message);
            }
        }

        Ok(())
    }
}
