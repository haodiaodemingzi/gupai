//! SMS验证码管理模块（内存版本）

use rand::Rng;
use std::collections::HashMap;
use std::sync::Mutex;
use tokio::time::{Duration, Instant};

pub struct SmsCodeService {
    codes: Mutex<HashMap<String, (String, Instant)>>,
}

impl Clone for SmsCodeService {
    fn clone(&self) -> Self {
        Self {
            codes: Mutex::new(HashMap::new()), // 创建一个新的空Map
        }
    }
}

impl SmsCodeService {
    pub fn new(_redis_url: &str) -> Result<Self, Box<dyn std::error::Error>> {
        Ok(Self {
            codes: Mutex::new(HashMap::new()),
        })
    }

    pub async fn generate_code(&self, phone: &str) -> Result<String, Box<dyn std::error::Error>> {
        let code = format!("{:06}", rand::thread_rng().gen_range(0..999999));

        // 存储验证码，设置5分钟过期
        let mut codes = self.codes.lock().unwrap();
        codes.insert(phone.to_string(), (code.clone(), Instant::now()));

        // TODO: 实际发送短信（集成短信服务）
        println!("Sending SMS code {} to {}", code, phone);

        Ok(code)
    }

    pub async fn verify_code(&self, phone: &str, code: &str) -> Result<bool, Box<dyn std::error::Error>> {
        let mut codes = self.codes.lock().unwrap();

        if let Some((stored_code, timestamp)) = codes.get(phone) {
            // 检查是否过期（5分钟）
            if timestamp.elapsed() > Duration::from_secs(300) {
                codes.remove(phone);
                return Ok(false);
            }

            let is_valid = stored_code == code;
            if is_valid {
                codes.remove(phone); // 验证成功后删除验证码
            }
            Ok(is_valid)
        } else {
            Ok(false)
        }
    }
}

