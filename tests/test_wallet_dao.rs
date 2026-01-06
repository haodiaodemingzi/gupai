//! 钱包DAO测试

#[cfg(test)]
mod tests {
    use sqlx::PgPool;
    use uuid::Uuid;
    use doudizhu_database::{Database, NewUser, WalletError};

    async fn setup_test_db() -> PgPool {
        let database_url = "postgres://postgres:postgres@localhost:5432/doudizhu_test";
        let pool = PgPool::connect(&database_url).await.unwrap();

        // 清理测试数据
        sqlx::query("TRUNCATE users CASCADE")
            .execute(&pool)
            .await
            .unwrap();

        pool
    }

    #[tokio::test]
    async fn test_deduct_with_version() {
        let pool = setup_test_db().await;
        let db = Database::new(pool);

        // 创建用户
        let user = db.user_dao.create(&NewUser {
            phone: "13800138002".to_string(),
            nickname: "测试用户3".to_string(),
            avatar_url: None,
            device_fp: None,
        }).await.unwrap();

        // 充值100积分
        db.wallet_dao.add_with_version(&user.id, 100, 0).await.unwrap();

        // 检查余额
        let balance = db.wallet_dao.get_balance(&user.id).await.unwrap();
        assert_eq!(balance.balance, 100);
        assert_eq!(balance.available, 100);

        // 扣减50积分
        db.wallet_dao.deduct_with_version(&user.id, 50, 1).await.unwrap();

        // 检查余额
        let balance = db.wallet_dao.get_balance(&user.id).await.unwrap();
        assert_eq!(balance.balance, 50);
        assert_eq!(balance.available, 50);
    }

    #[tokio::test]
    async fn test_insufficient_balance() {
        let pool = setup_test_db().await;
        let db = Database::new(pool);

        // 创建用户
        let user = db.user_dao.create(&NewUser {
            phone: "13800138003".to_string(),
            nickname: "测试用户4".to_string(),
            avatar_url: None,
            device_fp: None,
        }).await.unwrap();

        // 尝试扣减超过余额的积分
        let result = db.wallet_dao.deduct_with_version(&user.id, 100, 0).await;

        match result {
            Err(e) => {
                assert!(e.is::<WalletError>());
                let wallet_error = e.downcast_ref::<WalletError>().unwrap();
                assert!(matches!(wallet_error, WalletError::InsufficientBalance));
            }
            Ok(_) => panic!("Expected InsufficientBalance error"),
        }
    }

    #[tokio::test]
    async fn test_version_conflict() {
        let pool = setup_test_db().await;
        let db = Database::new(pool);

        // 创建用户
        let user = db.user_dao.create(&NewUser {
            phone: "13800138004".to_string(),
            nickname: "测试用户5".to_string(),
            avatar_url: None,
            device_fp: None,
        }).await.unwrap();

        // 充值
        db.wallet_dao.add_with_version(&user.id, 100, 0).await.unwrap();

        // 使用错误的版本号尝试扣减
        let result = db.wallet_dao.deduct_with_version(&user.id, 50, 999).await;

        match result {
            Err(e) => {
                assert!(e.is::<WalletError>());
                let wallet_error = e.downcast_ref::<WalletError>().unwrap();
                assert!(matches!(wallet_error, WalletError::VersionConflict));
            }
            Ok(_) => panic!("Expected VersionConflict error"),
        }
    }
}
