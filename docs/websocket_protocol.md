# WebSocket 通信协议

## 1. 基础规范
- **传输格式**: JSON (首期)，后期视性能需求可迁移至 Protobuf。
- **消息结构**:
  ```json
  {
    "type": "ACTION_TYPE",
    "payload": { ... },
    "id": "optional_request_id",
    "ts": 1735971380
  }
  ```

## 2. 核心消息类型

### 2.1 基础 (General)
- `C2S_HEARTBEAT`: 客户端心跳
- `S2C_HEARTBEAT_ACK`: 服务端心跳响应
- `S2C_ERROR`: 错误推送 (如 "token 异常", "积分不足")

### 2.2 匹配与房间 (Match & Room)
- `C2S_MATCH_JOIN`: 请求加入匹配
  - `payload: { "config_id": 1 }`
- `S2C_MATCH_SUCCESS`: 匹配成功
  - `payload: { "room_id": "uuid", "players": [...] }`
- `C2S_ROOM_READY`: 玩家准备
- `S2C_ROOM_STATE`: 房间状态广播 (包含玩家状态、倍数、底牌等)

### 2.3 游戏流程 (Game Flow)
- `S2C_GAME_START`: 游戏开始，发牌广播
  - `payload: { "hand_cards": [1, 2, 3...], "bottom_cards_hidden": true }`
- `S2C_LANDLORD_TURN`: 轮到谁叫地主
- `C2S_LANDLORD_CALL`: 叫/抢地主操作
  - `payload: { "score": 1/2/3/0 }`
- `S2C_LANDLORD_RESULT`: 地主确定广播
  - `payload: { "landlord_id": "uuid", "bottom_cards": [52, 53, 54] }`
- `S2C_PLAY_TURN`: 轮到谁出牌
- `C2S_PLAY_CARDS`: 玩家出牌操作
  - `payload: { "cards": [10, 11] }`
- `S2C_PLAY_CARDS_BROADCAST`: 玩家出牌广播
- `C2S_TRUSTEE_TOGGLE`: 开启/关闭托管

### 2.4 结算 (Settlement)
- `S2C_GAME_OVER`: 游戏结束结算广播
  - `payload: { "winner": 1, "points": { "uuid": +100, ... }, "multipliers": [...] }`

## 3. 重连逻辑 (Reconnection)
客户端连接成功后，首条消息应带上 `token` 鉴权。如果当前玩家在对局中，服务端应主动推送 `S2C_GAME_SNAPSHOT`。

- `S2C_GAME_SNAPSHOT`:
  - `payload`:
    ```json
    {
      "room_state": "PLAYING",
      "hand_cards": [...],
      "last_cards": [...],
      "turn_id": "uuid",
      "scores": {...},
      "history_actions": [...]
    }
    ```
