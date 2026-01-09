# 积分结算系统实现文档

## 概述

本文档描述了斗地主游戏中的积分结算系统的实现，包括前后端的交互流程和关键组件。

## 系统架构

### 后端组件

1. **结算处理器** (`backend/crates/game/src/core/settlement_processor.rs`)
   - `SettlementProcessor`: 处理游戏结束时的积分计算和存储
   - 集成 `ScoreService` 和 `RoomRulesService` 获取房间规则和存储积分记录

2. **积分服务** (`backend/crates/wallet/src/wallet.rs`)
   - `ScoreService`: 提供积分记录、积分历史查询、房间排行等功能
   - `RoomRulesService`: 提供房间规则管理功能

3. **WebSocket消息处理** (`backend/crates/websocket/src/message/handler.rs`)
   - 在游戏结束时自动触发结算计算
   - 将积分记录存储到数据库

### 前端组件

1. **积分详情对话框** (`client/lib/features/game/widgets/score/score_detail_dialog.dart`)
   - 展示倍数统计（总倍数、炸弹数、火箭数）
   - 展示玩家得分详情和胜负状态

2. **游戏同步服务** (`client/lib/features/game/services/game_sync_service.dart`)
   - 处理WebSocket消息中的积分数据
   - 解析 `GameOver` 消息中的倍数信息

3. **游戏状态管理** (`client/lib/features/game/providers/game_provider.dart`)
   - 存储积分和倍数信息
   - 提供更新积分的方法

## 数据流程

### 游戏结束时积分结算流程

```
1. 游戏结束检测
   ↓
2. WebSocket消息处理器检测 is_game_finished
   ↓
3. 调用 SettlementProcessor::process_settlement
   ↓
4. 获取房间规则 (RoomRulesService)
   ↓
5. 计算每个玩家的积分变化
   ↓
6. 创建积分记录 (ScoreRecord)
   ↓
7. 存储到数据库 (ScoreService)
   ↓
8. 生成 GameOver 消息
   ↓
9. 发送给客户端
   ↓
10. 前端显示积分详情对话框
```

## 数据库设计

### 核心表结构

#### score_records (积分记录表)
```sql
CREATE TABLE score_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL,
    room_id VARCHAR(255) NOT NULL,
    game_session_id UUID NOT NULL,
    score_change INTEGER NOT NULL,
    final_score INTEGER NOT NULL DEFAULT 0,
    multiplier INTEGER NOT NULL DEFAULT 1,
    bomb_count INTEGER NOT NULL DEFAULT 0,
    rocket_count INTEGER NOT NULL DEFAULT 0,
    is_winner BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

#### room_rules (房间规则表)
```sql
CREATE TABLE room_rules (
    id VARCHAR(255) PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    base_score INTEGER NOT NULL DEFAULT 1,
    max_score INTEGER NOT NULL DEFAULT 100,
    bomb_multiplier INTEGER NOT NULL DEFAULT 2,
    rocket_multiplier INTEGER NOT NULL DEFAULT 2,
    landlord_bid_multiplier INTEGER NOT NULL DEFAULT 3,
    max_bombs INTEGER NOT NULL DEFAULT 10,
    allow_rocket BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

#### game_settlements (游戏结算表)
```sql
CREATE TABLE game_settlements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    room_id VARCHAR(255) NOT NULL,
    game_session_id UUID NOT NULL,
    winner_id UUID NOT NULL,
    winner_role VARCHAR(50) NOT NULL,
    base_score INTEGER NOT NULL,
    landlord_multiplier INTEGER NOT NULL,
    bomb_count INTEGER NOT NULL,
    rocket_count INTEGER NOT NULL,
    total_multiplier INTEGER NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

#### player_settlement_details (玩家结算详情表)
```sql
CREATE TABLE player_settlement_details (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    settlement_id UUID NOT NULL REFERENCES game_settlements(id) ON DELETE CASCADE,
    player_id UUID NOT NULL,
    nickname VARCHAR(255) NOT NULL,
    role VARCHAR(50) NOT NULL,
    is_winner BOOLEAN NOT NULL,
    score_change INTEGER NOT NULL,
    final_score INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

## WebSocket消息格式

### GameOver 消息

#### 请求格式
```json
{
  "type": "GameOver",
  "room_id": "room123",
  "winner_id": "uuid",
  "winner_role": "Landlord",
  "scores": [
    {
      "player_id": "uuid",
      "nickname": "Player1",
      "is_winner": true,
      "score_change": 20
    }
  ],
  "bomb_count": 2,
  "rocket_count": 1,
  "total_multiplier": 8
}
```

#### 前端处理
```dart
void _handleGameOver(Map<String, dynamic>? payload) {
  final winnerId = payload['winner_id'] as String?;
  final scores = payload['scores'] as List?;
  final bombCount = payload['bomb_count'] as int? ?? 0;
  final rocketCount = payload['rocket_count'] as int? ?? 0;
  final totalMultiplier = payload['total_multiplier'] as int? ?? 1;

  // 传递积分和倍数信息
  _gameController.updateScores(scoreResults, bombCount, rocketCount, totalMultiplier);
}
```

## 前端显示

### ScoreDetailDialog 组件

显示内容包括：

1. **倍数统计**
   - 总倍数
   - 炸弹数量
   - 火箭数量

2. **玩家得分详情**
   - 玩家昵称
   - 胜负状态（胜利者有特殊标识）
   - 得分变化（正分为绿色，负分为红色）

3. **视觉设计**
   - 使用不同颜色区分胜负
   - 胜利者有奖杯图标
   - 得分变化有正负号显示

## 倍数计算规则

### 基础倍数
- 叫地主倍数：1倍、2倍、3倍

### 翻倍规则
- 炸弹：每个炸弹翻2倍
- 火箭：翻2倍（如果有）

### 总倍数计算公式
```
总倍数 = 叫地主倍数 × 2^炸弹数 × 2^火箭数
```

例如：
- 叫3分地主 + 2个炸弹 + 1个火箭 = 3 × 4 × 2 = 24倍

## 测试和验证

### 测试场景

1. **基础结算测试**
   - 无炸弹无火箭的游戏结算
   - 验证基础分数计算

2. **倍数计算测试**
   - 单个炸弹的倍数计算
   - 多个炸弹的倍数计算
   - 火箭的倍数计算

3. **胜负判定测试**
   - 地主胜利的结算
   - 农民胜利的结算
   - 积分的正确分配

## 总结

积分结算系统通过前后端的协作，实现了完整的积分计算、存储和展示功能。系统设计灵活，支持不同的房间规则和倍数计算，为玩家提供了详细的积分信息展示。
