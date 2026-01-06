//! 消息路由器

use crate::message::{Message, Response, Connection, Room};
use std::collections::HashMap;
use std::sync::{Arc, Mutex};
use tokio::sync::mpsc;
use tracing::{info, warn};

/// 消息路由器
#[derive(Clone)]
pub struct MessageRouter {
    connections: Arc<Mutex<HashMap<String, mpsc::UnboundedSender<String>>>>,
    connection_manager: ConnectionManager,
}

impl MessageRouter {
    pub fn new() -> Self {
        Self {
            connections: Arc::new(Mutex::new(HashMap::new())),
            connection_manager: ConnectionManager::new(),
        }
    }

    /// 添加连接
    pub fn add_connection(&self, user_id: String, sender: mpsc::UnboundedSender<String>) {
        let mut connections = self.connections.lock().unwrap();
        connections.insert(user_id.clone(), sender);
        self.connection_manager.add_connection(user_id);
    }

    /// 移除连接
    pub fn remove_connection(&self, user_id: &str) {
        let mut connections = self.connections.lock().unwrap();
        connections.remove(user_id);
        self.connection_manager.remove_connection(user_id);
    }

    /// 发送消息给指定用户
    pub fn send_to_user(&self, user_id: &str, message: String) -> Result<(), String> {
        let connections = self.connections.lock().unwrap();
        if let Some(sender) = connections.get(user_id) {
            sender.send(message)
                .map_err(|e| e.to_string())
        } else {
            Err(format!("用户 {} 未连接", user_id))
        }
    }

    /// 广播消息给房间所有玩家
    pub fn broadcast_to_room(&self, room_id: &str, message: String) {
        let players = self.connection_manager.get_room_players(room_id);
        let connections = self.connections.lock().unwrap();

        for player in players {
            if let Some(sender) = connections.get(&player) {
                let _ = sender.send(message.clone());
            }
        }
    }

    /// 广播消息给所有连接
    pub fn broadcast_all(&self, message: String) {
        let connections = self.connections.lock().unwrap();
        for sender in connections.values() {
            let _ = sender.send(message.clone());
        }
    }

    /// 获取连接管理器
    pub fn get_connection_manager(&self) -> &ConnectionManager {
        &self.connection_manager
    }

    /// 加入房间
    pub fn join_room(&self, user_id: &str, room_id: &str) {
        self.connection_manager.join_room(user_id, room_id);
        info!("用户 {} 加入房间 {}", user_id, room_id);
    }

    /// 离开房间
    pub fn leave_room(&self, user_id: &str) {
        self.connection_manager.leave_room(user_id);
        info!("用户 {} 离开房间", user_id);
    }
}
