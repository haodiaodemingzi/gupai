//! 消息处理器

use crate::message::{Message, Response};
use axum::extract::ws::WebSocket;
use futures::stream::{SplitSink, SplitStream};
use futures::SinkExt;
use tokio::sync::mpsc;
use tracing::{info, warn, error};

/// 消息处理器
pub struct MessageHandler {
    pub sender: mpsc::UnboundedSender<String>,
}

impl MessageHandler {
    pub fn new(sender: mpsc::UnboundedSender<String>) -> Self {
        Self { sender }
    }

    /// 处理消息
    pub async fn handle(&self, message: Message) -> Result<Response<()>, String> {
        info!("处理消息: {:?}", message);

        match message {
            Message::Ping => {
                Ok(Response::success(()))
            }
            Message::Pong => {
                Ok(Response::success(()))
            }
            Message::JoinRoom { room_id } => {
                info!("用户加入房间: {}", room_id);
                Ok(Response::success(()))
            }
            Message::LeaveRoom { room_id } => {
                info!("用户离开房间: {}", room_id);
                Ok(Response::success(()))
            }
            Message::StartGame { room_id } => {
                info!("开始游戏: {}", room_id);
                Ok(Response::success(()))
            }
            Message::PlayCards { room_id, cards } => {
                info!("出牌: {}, cards: {:?}", room_id, cards);
                Ok(Response::success(()))
            }
            Message::PassTurn { room_id } => {
                info!("不出: {}", room_id);
                Ok(Response::success(()))
            }
            Message::Error { code, message } => {
                error!("错误消息: {}, {}", code, message);
                Ok(Response::success(()))
            }
            Message::System { message } => {
                info!("系统消息: {}", message);
                Ok(Response::success(()))
            }
        }
    }

    /// 发送响应
    pub async fn send_response<T>(&self, response: Response<T>) -> Result<(), String>
    where
        T: serde::Serialize,
    {
        let json = serde_json::to_string(&response)
            .map_err(|e| e.to_string())?;

        self.sender
            .send(json)
            .map_err(|e| e.to_string())
    }

    /// 发送成功响应
    pub async fn send_success<T>(&self, data: T) -> Result<(), String>
    where
        T: serde::Serialize,
    {
        self.send_response(Response::success(data)).await
    }

    /// 发送错误响应
    pub async fn send_error(&self, message: String) -> Result<(), String> {
        self.send_response(Response::error(message)).await
    }
}
