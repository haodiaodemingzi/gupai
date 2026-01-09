//! WebSocket处理器

use axum::extract::ws::WebSocket;
use futures::StreamExt;
use serde_json;
use tokio::sync::mpsc;
use tracing::{info, warn, error};

use crate::message::{Message, Response, MessageHandler};
use crate::websocket::router::MessageRouter;

/// WebSocket处理器
#[derive(Clone, Copy)]
pub struct WebSocketHandler;

impl WebSocketHandler {
    pub fn new() -> Self {
        Self
    }

    /// 处理WebSocket连接
    pub async fn handle_connection(
        &self,
        user_id: String,
        mut websocket: WebSocket,
        message_router: MessageRouter,
    ) {
        info!("用户 {} 建立WebSocket连接", user_id);

        // 添加到连接管理器
        message_router.add_connection(user_id.clone(), mpsc::unbounded_channel().0);

        // 简单的消息处理循环
        while let Some(result) = websocket.next().await {
            match result {
                Ok(message) => {
                    match message {
                        axum::extract::ws::Message::Text(text) => {
                            if let Err(e) = self.handle_message(&user_id, &text, &message_router).await {
                                error!("处理消息出错: {}", e);
                            }
                        }
                        axum::extract::ws::Message::Close(_) => {
                            info!("用户 {} 关闭连接", user_id);
                            break;
                        }
                        _ => {
                            // 忽略其他类型的消息
                        }
                    }
                }
                Err(e) => {
                    error!("WebSocket接收错误: {}", e);
                    break;
                }
            }
        }

        // 清理资源
        message_router.remove_connection(&user_id);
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
