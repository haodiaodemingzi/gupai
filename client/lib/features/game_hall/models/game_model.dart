import 'package:flutter/material.dart';

/// 游戏模型
class GameModel {
  final String id;
  final String name;
  final String icon;
  final String description;
  final String route;
  final int playerCount;
  final GameStatus status;
  final GameCategory category;
  final Color themeColor;

  GameModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.description,
    required this.route,
    this.playerCount = 0,
    this.status = GameStatus.normal,
    this.category = GameCategory.card,
    this.themeColor = const Color(0xFF1E88E5),
  });

  factory GameModel.fromConfig(Map<String, dynamic> config) {
    return GameModel(
      id: config['id'] as String,
      name: config['name'] as String,
      icon: config['icon'] as String,
      description: config['description'] as String,
      route: config['route'] as String,
      playerCount: config['playerCount'] as int? ?? 0,
      status: GameStatus.values[config['status'] as int? ?? 0],
      category: GameCategory.values[config['category'] as int? ?? 0],
      themeColor: Color(config['themeColor'] as int? ?? 0xFF1E88E5),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
      'description': description,
      'route': route,
      'playerCount': playerCount,
      'status': status.index,
      'category': category.index,
      'themeColor': themeColor.toARGB32(),
    };
  }
}

/// 游戏状态
enum GameStatus {
  normal, // 正常
  maintenance, // 维护中
}

/// 游戏分类
enum GameCategory {
  card, // 棋牌类
  board, // 桌游类
  casual, // 休闲类
  competitive, // 竞技类
}

/// 游戏配置
class GameConfigs {
  static final List<Map<String, dynamic>> configs = [
    {
      'id': 'doudizhu',
      'name': '斗地主',
      'icon': '🃏',
      'description': '经典三人斗地主，智慧与运气并存',
      'route': '/room/list',
      'playerCount': 1286,
      'status': 0,
      'category': 0,
      'themeColor': 0xFF4CAF50,
    },
    {
      'id': 'douyou',
      'name': '斗牛',
      'icon': '🐮',
      'description': '刺激的牛牛对战，快来挑战',
      'route': '/room/list',
      'playerCount': 856,
      'status': 0,
      'category': 0,
      'themeColor': 0xFF2196F3,
    },
    {
      'id': 'dehua',
      'name': '德州扑克',
      'icon': '♠️',
      'description': '策略与心理的博弈',
      'route': '/room/list',
      'playerCount': 423,
      'status': 1,
      'category': 0,
      'themeColor': 0xFF9C27B0,
    },
    {
      'id': 'majiang',
      'name': '麻将',
      'icon': '🀄',
      'description': '国粹麻将，经典玩法',
      'route': '/room/list',
      'playerCount': 0,
      'status': 1,
      'category': 0,
      'themeColor': 0xFFF44336,
    },
  ];

  static List<GameModel> get games {
    return configs.map((config) => GameModel.fromConfig(config)).toList();
  }

  static GameModel? getById(String id) {
    try {
      return GameModel.fromConfig(configs.firstWhere((c) => c['id'] == id));
    } catch (e) {
      return null;
    }
  }
}
