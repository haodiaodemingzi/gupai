//! 连接管理

use std::collections::HashMap;
use std::sync::{Arc, Mutex};
use crate::message::{Connection, Room};

/// 连接管理器
#[derive(Clone)]
pub struct ConnectionManager {
    connections: Arc<Mutex<HashMap<String, Connection>>>,
    rooms: Arc<Mutex<HashMap<String, Room>>>,
}

impl ConnectionManager {
    pub fn new() -> Self {
        Self {
            connections: Arc::new(Mutex::new(HashMap::new())),
            rooms: Arc::new(Mutex::new(HashMap::new())),
        }
    }

    /// 添加连接
    pub fn add_connection(&self, user_id: String) {
        let mut connections = self.connections.lock().unwrap();
        connections.insert(
            user_id.clone(),
            Connection {
                user_id,
                room_id: None,
                is_alive: true,
            },
        );
    }

    /// 移除连接
    pub fn remove_connection(&self, user_id: &str) {
        let mut connections = self.connections.lock().unwrap();
        connections.remove(user_id);
    }

    /// 更新心跳
    pub fn update_heartbeat(&self, user_id: &str) {
        let mut connections = self.connections.lock().unwrap();
        if let Some(conn) = connections.get_mut(user_id) {
            conn.is_alive = true;
        }
    }

    /// 加入房间
    pub fn join_room(&self, user_id: &str, room_id: &str) {
        let mut connections = self.connections.lock().unwrap();
        if let Some(conn) = connections.get_mut(user_id) {
            conn.room_id = Some(room_id.to_string());
        }

        let mut rooms = self.rooms.lock().unwrap();
        rooms.entry(room_id.to_string()).or_insert_with(|| Room {
            id: room_id.to_string(),
            players: Vec::new(),
            game_state: None,
        });

        if let Some(room) = rooms.get_mut(room_id) {
            if !room.players.contains(&user_id.to_string()) {
                room.players.push(user_id.to_string());
            }
        }
    }

    /// 离开房间
    pub fn leave_room(&self, user_id: &str) {
        let mut connections = self.connections.lock().unwrap();
        let room_id = connections.get_mut(user_id)
            .and_then(|conn| conn.room_id.take());

        if let Some(room_id) = room_id {
            let mut rooms = self.rooms.lock().unwrap();
            if let Some(room) = rooms.get_mut(&room_id) {
                room.players.retain(|p| p != user_id);
            }
        }
    }

    /// 获取房间玩家
    pub fn get_room_players(&self, room_id: &str) -> Vec<String> {
        let rooms = self.rooms.lock().unwrap();
        rooms.get(room_id)
            .map(|room| room.players.clone())
            .unwrap_or_default()
    }

    /// 检查连接是否存在
    pub fn has_connection(&self, user_id: &str) -> bool {
        let connections = self.connections.lock().unwrap();
        connections.contains_key(user_id)
    }

    /// 获取连接信息
    pub fn get_connection(&self, user_id: &str) -> Option<Connection> {
        let connections = self.connections.lock().unwrap();
        connections.get(user_id).cloned()
    }
}
