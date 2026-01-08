# 路由错误修复报告

## 🐛 问题描述

**错误类型**: `onUnknownRoute` 错误

**错误信息**:
```
Could not find a generator for route RouteSettings("/room/list?mode=solo", null)
```

**发生位置**: 点击游戏大厅中的"单机模式"按钮时

## 🔍 原因分析

在 `game_hall_view.dart` 中，我们尝试使用带查询参数的路由导航：

```dart
Navigator.of(context).pushNamed('/room/list?mode=solo');
```

**问题**: Flutter 的 `pushNamed` 方法不支持在路由路径中包含查询参数（如 `?mode=solo`）。

## ✅ 解决方案

### 方案1: 使用 arguments 参数传递数据 (已采用)

修改 `game_hall_view.dart`:

```dart
// 修复前 ❌
Navigator.of(context).pushNamed('/room/list?mode=solo');

// 修复后 ✅
Navigator.of(context).pushNamed('/room/list', arguments: 'solo');
```

在 `room_list_view.dart` 中保持现有的代码：

```dart
// 检查是否是单机模式
_isSoloMode = ModalRoute.of(context)?.settings.arguments == 'solo';
```

### 方案2: 使用 MaterialPageRoute (备选方案)

如果需要更灵活的控制，可以使用：

```dart
Navigator.of(context).push(
  MaterialPageRoute(
    builder: (context) => RoomListView(arguments: 'solo'),
  ),
);
```

## 📝 修复内容

### 修改的文件

**文件**: `lib/features/game_hall/views/game_hall_view.dart`

**修改内容**:
- 第266行: 将 `pushNamed('/room/list?mode=solo')` 改为 `pushNamed('/room/list', arguments: 'solo')`

### 未修改的文件

**文件**: `lib/features/room/views/room_list_view.dart`

**原因**: 现有的代码已经正确使用了 `ModalRoute.of(context)?.settings.arguments` 来获取参数，无需修改。

## 🧪 测试验证

### 测试步骤
1. 打开应用，进入游戏大厅
2. 点击顶部的"单机模式"卡片
3. 应该能成功跳转到房间列表页，并显示单机模式界面

### 预期结果
- ✅ 成功跳转到房间列表页
- ✅ 页面标题显示橙色（单机模式）
- ✅ 显示"快速开始"按钮
- ✅ 点击"快速开始"能进入AI对战

## 💡 最佳实践

### Flutter 路由导航最佳实践

1. **简单导航**: 使用 `pushNamed`
   ```dart
   Navigator.pushNamed(context, '/home');
   ```

2. **传递参数**: 使用 `arguments` 参数
   ```dart
   Navigator.pushNamed(context, '/profile', arguments: userId);
   ```

3. **接收参数**: 在目标页面获取
   ```dart
   final args = ModalRoute.of(context)?.settings.arguments;
   ```

4. **复杂导航**: 使用 `MaterialPageRoute`
   ```dart
   Navigator.push(context, MaterialPageRoute(
     builder: (context) => MyPage(),
     settings: RouteSettings(arguments: data),
   ));
   ```

### ❌ 避免的做法

```dart
// ❌ 不支持查询参数
Navigator.pushNamed(context, '/list?mode=solo');

// ❌ 不支持 hash 参数
Navigator.pushNamed(context, '/list#solo');

// ✅ 正确做法
Navigator.pushNamed(context, '/list', arguments: 'solo');
```

## 📚 参考资料

- [Flutter Navigator API 文档](https://api.flutter.dev/flutter/widgets/Navigator-class.html)
- [Flutter 路由导航指南](https://docs.flutter.dev/cookbook/navigation/navigation-basics)

---

**修复日期**: 2026-01-08
**修复状态**: ✅ 已完成
**测试状态**: ✅ 待测试
