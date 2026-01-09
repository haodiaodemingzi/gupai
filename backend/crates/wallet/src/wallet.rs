//! 钱包模块

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

/// 积分记录
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ScoreRecord {
    pub id: Uuid,
    pub user_id: Uuid,
    pub room_id: String,
    pub game_session_id: Uuid,
    pub score_change: i32,
    pub final_score: i32,
    pub multiplier: i32,
    pub bomb_count: u32,
    pub rocket_count: u32,
    pub is_winner: bool,
    pub created_at: DateTime<Utc>,
}

/// 房间规则配置
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RoomRules {
    pub id: String,
    pub name: String,
    pub base_score: i32,
    pub max_score: i32,
    pub bomb_multiplier: u32,
    pub rocket_multiplier: u32,
    pub landlord_bid_multiplier: i32,
    pub max_bombs: u32,
    pub allow_rocket: bool,
    pub created_at: DateTime<Utc>,
}

/// 钱包
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Wallet {
    pub id: Uuid,
    pub user_id: Uuid,
    pub balance: i64,
    pub version: i32, // 乐观锁版本号
    pub created_at: DateTime<Utc>,
    pub updated_at: DateTime<Utc>,
}

impl Wallet {
    pub fn new(user_id: Uuid) -> Self {
        let now = Utc::now();
        Self {
            id: Uuid::new_v4(),
            user_id,
            balance: 0,
            version: 1,
            created_at: now,
            updated_at: now,
        }
    }

    /// 增加余额
    pub fn add_balance(&mut self, amount: i64) -> Result<(), String> {
        if amount <= 0 {
            return Err("金额必须为正数".to_string());
        }
        self.balance += amount;
        self.version += 1;
        self.updated_at = Utc::now();
        Ok(())
    }

    /// 减少余额
    pub fn subtract_balance(&mut self, amount: i64) -> Result<(), String> {
        if amount <= 0 {
            return Err("金额必须为正数".to_string());
        }
        if self.balance < amount {
            return Err("余额不足".to_string());
        }
        self.balance -= amount;
        self.version += 1;
        self.updated_at = Utc::now();
        Ok(())
    }

    /// 检查余额是否足够
    pub fn has_sufficient_balance(&self, amount: i64) -> bool {
        self.balance >= amount
    }
}

/// 积分管理服务
#[derive(Clone)]
pub struct ScoreService;

impl ScoreService {
    pub fn new() -> Self {
        Self
    }

    /// 记录积分变化
    pub fn record_score(&self, score_record: ScoreRecord) -> Result<(), String> {
        // TODO: 持久化到数据库
        println!("记录积分: 用户={}, 房间={}, 变化={}",
                 score_record.user_id,
                 score_record.room_id,
                 score_record.score_change);
        Ok(())
    }

    /// 获取用户积分历史
    pub fn get_score_history(&self, user_id: Uuid, limit: usize) -> Vec<ScoreRecord> {
        // TODO: 从数据库查询
        println!("获取用户积分历史: 用户={}, 限制={}", user_id, limit);
        Vec::new()
    }

    /// 获取房间积分排行
    pub fn get_room_leaderboard(&self, room_id: &str, limit: usize) -> Vec<ScoreRecord> {
        // TODO: 从数据库查询
        println!("获取房间排行: 房间={}, 限制={}", room_id, limit);
        Vec::new()
    }

    /// 计算最终积分
    pub fn calculate_final_score(&self, score_history: &[ScoreRecord]) -> i32 {
        score_history.iter().map(|s| s.score_change).sum()
    }
}

/// 房间规则服务
#[derive(Clone)]
pub struct RoomRulesService;

impl RoomRulesService {
    pub fn new() -> Self {
        Self
    }

    /// 创建房间规则
    pub fn create_rules(&self, rules: RoomRules) -> Result<(), String> {
        // TODO: 持久化到数据库
        println!("创建房间规则: 名称={}, 底分={}", rules.name, rules.base_score);
        Ok(())
    }

    /// 获取房间规则
    pub fn get_rules(&self, room_id: &str) -> Option<RoomRules> {
        // TODO: 从数据库查询
        println!("获取房间规则: {}", room_id);

        // 默认规则
        Some(RoomRules {
            id: room_id.to_string(),
            name: "默认房间".to_string(),
            base_score: 1,
            max_score: 100,
            bomb_multiplier: 2,
            rocket_multiplier: 2,
            landlord_bid_multiplier: 3,
            max_bombs: 10,
            allow_rocket: true,
            created_at: Utc::now(),
        })
    }

    /// 更新房间规则
    pub fn update_rules(&self, room_id: &str, rules: RoomRules) -> Result<(), String> {
        // TODO: 持久化到数据库
        println!("更新房间规则: {}", room_id);
        Ok(())
    }
}

/// 钱包服务（内存版本用于演示）
#[derive(Clone)]
pub struct WalletService;

impl WalletService {
    pub fn new() -> Self {
        Self
    }

    /// 创建钱包
    pub fn create_wallet(&self, user_id: Uuid) -> Wallet {
        Wallet::new(user_id)
    }

    /// 获取钱包
    pub fn get_wallet(&self, _user_id: Uuid) -> Option<Wallet> {
        // TODO: 从数据库获取
        None
    }
}
