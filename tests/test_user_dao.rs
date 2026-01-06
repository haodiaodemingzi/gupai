//! 用户DAO测试

#[cfg(test)]
mod tests {
    use sqlx::PgPool;
    use uuid::Uuid;
    use doudizhu_database::{Database, NewUser, UpdateUser};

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
    async fn test_create_user() {
        let pool = setup_test_db().await;
        let db = Database::new(pool);

        let new_user = NewUser {
            phone: "13800138000".to_string(),
            nickname: "测试用户".to_string(),
            avatar_url: None,
            device_fp: Some("test_device".to_string()),
        };

        let user = db.user_dao.create(&new_user).await.unwrap();
        assert_eq!(user.phone, "13800138000");
        assert_eq!(user.nickname, "测试用户");
    }

    #[tokio::test]
    async fn test_find_user_by_phone() {
        let pool = setup_test_db().await;
        let db = Database::new(pool);

        // 创建用户
        let new_user = NewUser {
            phone: "13800138001".to_string(),
            nickname: "测试用户2".to_string(),
            avatar_url: None,
            device_fp: None,
        };
        db.user_dao.create(&new_user).await.unwrap();

        // 查找用户
        let user = db.user_dao.find_by_phone("13800138001").await.unwrap();
        assert!(user.is_some());
        assert_eq!(user.unwrap().phone, "13800138001");
    }

    #[tokio::test]
    async fn test_update_user() {
        let pool = setup_test_db().await;
        let db = Database::new(pool);

        // 创建用户
        let new_user = NewUser {
            phone: "13800138002".to_string(),
            nickname: "原始昵称".to_string(),
            avatar_url: None,
            device_fp: None,
        };
        let user = db.user_dao.create(&new_user).await.unwrap();

        // 更新用户
        let update = UpdateUser {
            nickname: Some("新昵称".to_string()),
            avatar_url: Some("http://example.com/avatar.png".to_string()),
            device_fp: None,
        };

        let updated = db.user_dao.update(&user.id, &update).await.unwrap();
        assert!(updated.is_some());
        assert_eq!(updated.unwrap().nickname, "新昵称");
    }
}
