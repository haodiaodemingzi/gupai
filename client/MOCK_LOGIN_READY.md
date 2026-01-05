# Flutter Mock 登录已就绪 🚀

## ✅ 已完成的工作

### 1. 认证系统 (Mock)
- ✅ `auth_provider.dart` - 认证状态管理
  - 支持手机号+验证码登录
  - 支持游客登录
  - 自动保存用户信息

- ✅ `user_model.dart` - 用户数据模型
  - 完整的用户属性
  - JSON 序列化支持

### 2. 登录页面更新
- ✅ `login_view.dart` - 完整的登录页面
  - 手机号输入（默认: 13800138000）
  - 验证码输入（默认: 123456）
  - 登录按钮（带加载状态）
  - 游客登录按钮
  - 错误提示
  - Mock 测试提示

### 3. 首页 (游戏大厅)
- ✅ `home_view.dart` - 完整的游戏大厅
  - 用户信息展示（头像、昵称、金币、钻石）
  - 快速开始按钮
  - 场次选择列表
  - 退出登录功能

### 4. 路由配置
- ✅ `routes.dart` - 路由管理
  - 登录页 -> `/login`
  - 首页 -> `/home`
  - 房间 -> `/room`
  - 游戏 -> `/game`

## 🎯 登录方式

### Mock 测试登录
```
手机号: 13800138000
验证码: 任意6位数字 (如: 123456)
```

### 游客登录
点击 "游客登录" 按钮即可

## 🚀 启动步骤

### 步骤 1: 运行 Flutter

```bash
cd C:\Users\me\src\gupai\client

# 检查可用设备
flutter devices

# 启动应用
flutter run
```

### 步骤 2: 选择设备

如果你有多个设备连接，Flutter 会让你选择：
```
Found 2 connected devices:
  Windows (desktop) • windows • windows-x64    • Microsoft Windows [版本 10.0.26100]
  Chrome            • web     • web-javascript • Google Chrome 130.0.0.0
```

推荐使用 **Windows (desktop)** 或 **Chrome** 进行测试。

### 步骤 3: 测试登录

1. 应用启动后，看到登录页面
2. 默认手机号: `13800138000`
3. 默认验证码: `123456`
4. 点击 **"登录 / 注册"** 按钮
5. 等待 1 秒（Mock 延迟）
6. 自动跳转到游戏大厅

## 📱 登录后可以做什么

### 1. 查看用户信息
- 头像（随机生成）
- 昵称（如：玩家3800）
- 金币: 10000
- 钻石: 100
- VIP 等级: 1

### 2. 快速开始
- **立即匹配** - 随机对手（模拟）
- **创建房间** - 邀请好友（模拟）

### 3. 场次选择
- **初级场** - 底分10，无门槛
- **中级场** - 底分100，门槛1000
- **高级场** - 底分1000，门槛10000

### 4. 退出登录
点击右上角 **退出登录** 按钮

## 🔧 技术细节

### AuthState 状态
```dart
enum AuthState {
  initial,      // 初始状态
  loading,      // 加载中
  authenticated, // 已登录
  unauthenticated, // 未登录
  error,        // 错误
}
```

### Provider 列表
```dart
authStateProvider    // 认证状态
currentUserProvider  // 当前用户
isAuthenticatedProvider // 是否已登录
```

### Mock 数据
- 登录延迟: 1 秒
- 游客金币: 1000
- 注册用户金币: 10000
- 游客钻石: 10
- 注册用户钻石: 100

## 📂 文件结构

```
client/lib/
├── main.dart                           # 应用入口
├── config/
│   └── routes.dart                     # 路由配置
├── core/
│   ├── theme/
│   │   └── app_theme.dart              # 主题配置
│   └── widgets/
│       └── adaptive_layout.dart        # 自适应布局
└── features/
    ├── auth/
    │   ├── providers/
    │   │   └── auth_provider.dart      # 认证状态管理
    │   ├── models/
    │   │   └── user_model.dart         # 用户模型
    │   └── views/
    │       └── login_view.dart         # 登录页面
    └── home/
        └── views/
            └── home_view.dart          # 游戏大厅
```

## 🐛 已知问题

### 1. 401 令牌错误
这个问题与 Git 认证相关，不影响 Flutter 应用运行。

**解决方法**:
- 检查 Git 凭证
- 更新 Git Personal Access Token
- 使用 Git Credential Manager

### 2. 后端 API 未连接
当前使用 Mock 数据，后端 API 需要修复编译错误后才能使用。

## 💡 提示

### 热重载
在 Flutter 运行状态下：
- 按 `r` - 热重载
- 按 `R` - 热重启
- 按 `h` - 显示帮助
- 按 `q` - 退出

### 调试模式
应用会自动在调试模式下运行，支持：
- 断点调试
- 日志输出
- 性能分析

## 🎉 测试清单

- [ ] 应用启动成功
- [ ] 看到登录页面
- [ ] 输入手机号和验证码
- [ ] 点击登录按钮
- [ ] 看到加载状态（1秒）
- [ ] 自动跳转到游戏大厅
- [ ] 显示用户信息
- [ ] 查看场次列表
- [ ] 点击场次进入（显示 Toast）
- [ ] 点击退出登录
- [ ] 返回登录页面

---

**准备好了吗？运行 `flutter run` 开始测试！** 🚀

有任何问题随时告诉我！
