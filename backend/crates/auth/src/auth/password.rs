//! 密码哈希工具模块

use bcrypt::{hash, verify, DEFAULT_COST};
use anyhow::Result;

/// 哈希密码
pub fn hash_password(password: &str) -> Result<String> {
    let hashed = hash(password, DEFAULT_COST)?;
    Ok(hashed)
}

/// 验证密码
pub fn verify_password(password: &str, hash: &str) -> Result<bool> {
    let is_valid = verify(password, hash)?;
    Ok(is_valid)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_hash_and_verify() {
        let password = "test_password_123";
        let hash = hash_password(password).unwrap();

        // 密码不应该相同
        assert_ne!(password, hash);

        // 验证应该成功
        assert!(verify_password(password, &hash).unwrap());

        // 错误密码应该验证失败
        assert!(!verify_password("wrong_password", &hash).unwrap());
    }

    #[test]
    fn test_different_hashes() {
        let password = "same_password";
        let hash1 = hash_password(password).unwrap();
        let hash2 = hash_password(password).unwrap();

        // 相同密码应该生成不同的哈希值（因为包含随机盐）
        assert_ne!(hash1, hash2);

        // 但都应该能验证成功
        assert!(verify_password(password, &hash1).unwrap());
        assert!(verify_password(password, &hash2).unwrap());
    }
}
