# 斗地主后端 API 文档

## 服务地址

| 服务 | 地址 |
|------|------|
| HTTP API | `http://localhost:3000` |
| WebSocket | `ws://localhost:3001` |

---

## 一、HTTP API

### 1. 健康检查

**GET** `/health`

**响应示例**
```json
{
  "status": "ok",
  "service": "doudizhu-backend"
}
```

---

### 2. 用户登录

**POST** `/api/v1/auth/login`

**请求参数**
```json
{
  "username": "string",
  "password": "string"
}
```

**响应示例 (成功)**
```json
{
  "success": true,
  "user": {
    "id": "uuid-string",
    "phone": "13800138000",
    "nickname": "玩家昵称",
    "avatar_url": "https://..."
  },
  "tokens": {
    "access_token": "eyJhbGciOiJIUzI1NiIs...",
    "refresh_token": "eyJhbGciOiJIUzI1NiIs...",
    "expires_in": 86400
  }
}
```

**响应示例 (失败)**
```json
{
  "success": false,
  "error": "用户名或密码错误"
}
```

---

### 3. 用户注册

**POST** `/api/v1/auth/register`

**请求参数**
```json
{
  "username": "string",
  "password": "string",
  "phone": "13800138000",
  "nickname": "玩家昵称"
}
```

**响应示例 (成功)**
```json
{
  "success": true,
  "user": {
    "id": "uuid-string",
    "phone": "13800138000",
    "nickname": "玩家昵称",
    "avatar_url": null
  },
  "tokens": {
    "access_token": "eyJhbGciOiJIUzI1NiIs...",
    "refresh_token": "eyJhbGciOiJIUzI1NiIs...",
    "expires_in": 86400
  }
}
```

**响应示例 (失败)**
```json
{
  "success": false,
  "error": "用户名已存在"
}
```

---

### 4. 创建房间

**POST** `/api/v1/rooms`

**请求参数**
```json
{
  "name": "房间名称",
  "config_id": 1
}
```

**响应示例 (成功)**
```json
{
  "success": true,
  "data": {
    "id": "uuid-string",
    "room_code": "123456",
    "name": "房间名称",
    "host_id": "uuid-string",
    "config_id": 1,
    "status": 0,
    "max_players": 3,
    "current_players": 1,
    "created_at": "2024-01-01T12:00:00Z"
  }
}
```

**响应字段说明**

| 字段 | 类型 | 说明 |
|------|------|------|
| room_code | string | 6位房间码，用于分享和加入 |
| status | int | 房间状态：0=等待中，1=游戏中，2=已结束 |

---

### 5. 获取房间列表

**GET** `/api/v1/rooms`

**响应示例**
```json
{
  "success": true,
  "rooms": [
    {
      "id": "uuid-string",
      "room_code": "123456",
      "name": "房间名称",
      "host_id": "uuid-string",
      "config_id": 1,
      "status": 0,
      "max_players": 3,
      "current_players": 2,
      "created_at": "2024-01-01T12:00:00Z"
    }
  ],
  "total": 1
}
```

---

### 6. 通过房间号获取房间

**GET** `/api/v1/rooms/{roomCode}`

**路径参数**

| 参数 | 类型 | 说明 |
|------|------|------|
| roomCode | string | 6位房间码 |

**响应示例**
```json
{
  "success": true,
  "data": {
    "id": "uuid-string",
    "room_code": "123456",
    "name": "房间名称",
    "host_id": "uuid-string",
    "config_id": 1,
    "status": 0,
    "max_players": 3,
    "current_players": 2,
    "created_at": "2024-01-01T12:00:00Z"
  }
}
```

---

### 7. 搜索房间

**GET** `/api/v1/rooms/search?q={keyword}&status={status}`

**查询参数**

| 参数 | 类型 | 说明 |
|------|------|------|
| q | string | 搜索关键词（房间名或房间码） |
| status | int | 房间状态筛选 |

**响应示例**
```json
{
  "success": true,
  "rooms": [...],
  "total": 10
}
```

---

## 二、WebSocket API

### 连接地址

```
ws://localhost:3001/ws/{user_id}
```

**连接示例**
```javascript
const ws = new WebSocket('ws://localhost:3001/ws/user-uuid-123');
```

### 消息格式

所有消息使用 JSON 格式：

```json
{
  "type": "MESSAGE_TYPE",
  "payload": { ... },
  "ts": 1735971380
}
```

---

### 2.1 客户端 -> 服务端消息

#### 心跳

```json
{ "type": "Ping" }
```

#### 加入房间

```json
{
  "type": "JoinRoom",
  "payload": {
    "room_id": "uuid-string"
  }
}
```

#### 离开房间

```json
{
  "type": "LeaveRoom",
  "payload": {
    "room_id": "uuid-string"
  }
}
```

#### 开始游戏

```json
{
  "type": "StartGame",
  "payload": {
    "room_id": "uuid-string"
  }
}
```

#### 出牌

```json
{
  "type": "PlayCards",
  "payload": {
    "room_id": "uuid-string",
    "cards": ["S3", "H5", "D7"]
  }
}
```

**牌面表示法**: `花色+点数`
- 花色: S=黑桃, H=红桃, D=方片, C=梅花, J=王
- 点数: 3-10, J, Q, K, A, 2
- 王: SJ=小王, BJ=大王

#### 过牌

```json
{
  "type": "PassTurn",
  "payload": {
    "room_id": "uuid-string"
  }
}
```

#### 洗牌请求

```json
{
  "type": "ShuffleRequest",
  "payload": {
    "room_id": "uuid-string"
  }
}
```

---

### 2.2 服务端 -> 客户端消息

#### 连接成功

```json
{
  "type": "Connected",
  "user_id": "uuid-string"
}
```

#### 心跳响应

```json
{ "type": "Pong" }
```

#### 洗牌完成

```json
{
  "type": "ShuffleDone",
  "payload": {
    "room_id": "uuid-string",
    "shuffled": true,
    "seed": "2024-01-01T12:00:00Z"
  }
}
```

#### 游戏开始

```json
{
  "type": "GameStart",
  "payload": {
    "room_id": "uuid-string",
    "hand_cards": ["S3", "H5", "D7", ...],
    "bottom_cards": ["SJ", "BJ", "S2"],
    "landlord_id": "uuid-string"
  }
}
```

#### 出牌广播

```json
{
  "type": "PlayCardsBroadcast",
  "payload": {
    "room_id": "uuid-string",
    "player_id": "uuid-string",
    "cards": ["S3", "H5", "D7"],
    "card_type": "Triple"
  }
}
```

**牌型类型 (card_type)**

| 类型 | 说明 |
|------|------|
| Single | 单张 |
| Pair | 对子 |
| Triple | 三张 |
| TripleWithSingle | 三带一 |
| TripleWithPair | 三带二 |
| Straight | 顺子 |
| ConsecutivePairs | 连对 |
| Airplane | 飞机 |
| Bomb | 炸弹 |
| Rocket | 火箭 |
| FourWithTwo | 四带二 |
| FourWithTwoPairs | 四带两对 |

#### 游戏结束/结算

```json
{
  "type": "GameOver",
  "payload": {
    "room_id": "uuid-string",
    "winner_id": "uuid-string",
    "winner_role": "Landlord",
    "scores": [
      {
        "player_id": "uuid-string",
        "nickname": "玩家1",
        "is_winner": true,
        "score_change": 160
      },
      {
        "player_id": "uuid-string",
        "nickname": "玩家2",
        "is_winner": false,
        "score_change": -80
      },
      {
        "player_id": "uuid-string",
        "nickname": "玩家3",
        "is_winner": false,
        "score_change": -80
      }
    ],
    "bomb_count": 2,
    "rocket_count": 0,
    "total_multiplier": 8
  }
}
```

**结算规则**

- 底分 × 叫地主倍数 × 2^炸弹数 × 2^火箭数 = 总倍数
- 赢家得分 = 底分 × 总倍数 × 2 (赢两家)
- 输家扣分 = 底分 × 总倍数

#### 错误消息

```json
{
  "type": "Error",
  "payload": {
    "code": 1001,
    "message": "积分不足，无法进入房间"
  }
}
```

#### 系统消息

```json
{
  "type": "System",
  "payload": {
    "message": "玩家 xxx 进入了房间"
  }
}
```

---

## 三、游戏流程

### 3.1 完整对局流程

```
1. 玩家登录 -> 获取 token
2. 创建/加入房间 -> 获取 room_id
3. WebSocket 连接 -> 3人齐后开始
4. 洗牌 (可选) -> 后端洗牌
5. 发牌 -> 每人17张，底牌3张
6. 叫地主 -> 1/2/3倍或不叫
7. 出牌循环 -> 出牌/过牌
8. 有人出完牌 -> 结算
```

### 3.2 断线重连

客户端重连时携带 token，服务端返回当前房间快照。

---

## 四、错误码

| 错误码 | 说明 |
|--------|------|
| 1001 | 积分不足 |
| 1002 | 房间已满 |
| 1003 | 房间不存在 |
| 1004 | 不在房间中 |
| 1005 | 不是你的回合 |
| 1006 | 出牌不合法 |
| 1007 | token 过期 |
| 1008 | 用户被封禁 |

---

## 五、牌型表示

### 5.1 牌面编码

```
花色: S=黑桃, H=红桃, D=方片, C=梅花, J=王
点数: 3,4,5,6,7,8,9,10,J,Q,K,A,2
王:   SJ=小王, BJ=大王
```

### 5.2 示例

| 牌面 | 编码 |
|------|------|
| 黑桃3 | S3 |
| 红桃A | HA |
| 方片K | DK |
| 梅花2 | C2 |
| 小王 | SJ |
| 大王 | BJ |
