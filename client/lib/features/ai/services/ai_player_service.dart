import 'dart:math';
import '../../room/models/room_model.dart';

/// AI玩家难度等级
enum AiDifficulty {
  easy,    // 简单
  normal,  // 普通
  hard,    // 困难
}

/// AI玩家信息
class AiPlayer {
  final int id;  // 负数ID，如 -1, -2
  final String name;
  final AiDifficulty difficulty;

  const AiPlayer({
    required this.id,
    required this.name,
    this.difficulty = AiDifficulty.normal,
  });

  factory AiPlayer.create(int index) {
    final names = ['AI玩家1', 'AI玩家2', 'AI玩家3', 'AI玩家4', 'AI玩家5'];
    return AiPlayer(
      id: -(index + 1),  // -1, -2, -3, etc.
      name: names[index % names.length],
      difficulty: AiDifficulty.normal,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'difficulty': difficulty.name,
    };
  }

  factory AiPlayer.fromJson(Map<String, dynamic> json) {
    return AiPlayer(
      id: json['id'] as int,
      name: json['name'] as String,
      difficulty: AiDifficulty.values.firstWhere(
        (e) => e.name == json['difficulty'],
        orElse: () => AiDifficulty.normal,
      ),
    );
  }
}

/// AI玩家服务
class AiPlayerService {
  static final List<AiPlayer> _aiPlayers = [];

  /// 获取所有AI玩家
  static List<AiPlayer> getAiPlayers() {
    return List.unmodifiable(_aiPlayers);
  }

  /// 添加AI玩家
  static AiPlayer addAiPlayer() {
    final ai = AiPlayer.create(_aiPlayers.length);
    _aiPlayers.add(ai);
    return ai;
  }

  /// 移除AI玩家
  static void removeAiPlayer(int aiId) {
    _aiPlayers.removeWhere((player) => player.id == aiId);
  }

  /// 清空所有AI玩家
  static void clearAll() {
    _aiPlayers.clear();
  }

  /// 根据房间配置生成AI玩家列表
  static List<AiPlayer> generateForRoom(RoomModel room, {int count = 2}) {
    clearAll();
    final List<AiPlayer> aiList = [];
    for (int i = 0; i < count; i++) {
      aiList.add(AiPlayer.create(i));
    }
    _aiPlayers.addAll(aiList);
    return aiList;
  }

  /// 获取房间中的AI玩家数量
  static int getAiPlayerCount() {
    return _aiPlayers.length;
  }

  /// 检查ID是否为AI玩家
  static bool isAiPlayer(int playerId) {
    return playerId < 0;
  }

  /// 获取AI玩家的难度设置
  static AiDifficulty getAiDifficulty(int aiId) {
    final ai = _aiPlayers.firstWhere(
      (player) => player.id == aiId,
      orElse: () => throw Exception('AI player not found: $aiId'),
    );
    return ai.difficulty;
  }

  /// 设置AI玩家难度
  static void setAiDifficulty(int aiId, AiDifficulty difficulty) {
    final index = _aiPlayers.indexWhere((player) => player.id == aiId);
    if (index != -1) {
      _aiPlayers[index] = _aiPlayers[index].copyWith(difficulty: difficulty);
    }
  }
}

extension on AiPlayer {
  AiPlayer copyWith({
    int? id,
    String? name,
    AiDifficulty? difficulty,
  }) {
    return AiPlayer(
      id: id ?? this.id,
      name: name ?? this.name,
      difficulty: difficulty ?? this.difficulty,
    );
  }
}
