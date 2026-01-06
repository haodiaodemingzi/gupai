//! 数据访问对象模块

pub mod user_dao;
pub mod wallet_dao;
pub mod room_dao;
pub mod ledger_dao;
pub mod announcement_dao;
pub mod audit_dao;

pub use user_dao::*;
pub use wallet_dao::*;
pub use room_dao::*;
pub use ledger_dao::*;
pub use announcement_dao::*;
pub use audit_dao::*;

use sqlx::PgPool;

/// 数据库访问入口
pub struct Database {
    pub user_dao: UserDao,
    pub wallet_dao: WalletDao,
    pub room_dao: RoomDao,
    pub ledger_dao: LedgerDao,
    pub announcement_dao: AnnouncementDao,
    pub audit_dao: AuditDao,
}

impl Database {
    pub fn new(pool: PgPool) -> Self {
        Self {
            user_dao: UserDao::new(pool.clone()),
            wallet_dao: WalletDao::new(pool.clone()),
            room_dao: RoomDao::new(pool.clone()),
            ledger_dao: LedgerDao::new(pool.clone()),
            announcement_dao: AnnouncementDao::new(pool.clone()),
            audit_dao: AuditDao::new(pool),
        }
    }
}
