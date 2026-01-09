//! 斗地主WebSocket网关

pub mod websocket;
pub mod message;

// 明确导出，避免命名冲突
pub use websocket::WebSocketHandler;
pub use message::GameMessage;

// 重新导出MessageRouter从websocket模块
pub use crate::websocket::router::MessageRouter;
