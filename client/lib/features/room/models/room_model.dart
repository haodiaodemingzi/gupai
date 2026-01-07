class RoomModel {
  final String id;
  final String name;
  final String roomCode;
  final String hostId;
  final int configId;
  final int status;
  final int maxPlayers;
  final int currentPlayers;
  final DateTime? createdAt;
  
  // 配置相关字段（从 config 获取）
  final int baseScore;
  final int minScore;
  final int multiplier;

  RoomModel({
    required this.id,
    required this.name,
    this.roomCode = '',
    this.hostId = '',
    this.configId = 1,
    required this.status,
    this.maxPlayers = 3,
    this.currentPlayers = 0,
    this.createdAt,
    this.baseScore = 10,
    this.minScore = 0,
    this.multiplier = 1,
  });

  /// 从后端 API 响应创建
  factory RoomModel.fromJson(Map<String, dynamic> json) {
    return RoomModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      roomCode: json['room_code'] as String? ?? '',
      hostId: json['host_id'] as String? ?? '',
      configId: json['config_id'] as int? ?? 1,
      status: json['status'] as int? ?? 0,
      maxPlayers: json['max_players'] as int? ?? 3,
      currentPlayers: json['current_players'] as int? ?? 0,
      createdAt: json['created_at'] != null 
          ? DateTime.tryParse(json['created_at'] as String) 
          : null,
      baseScore: json['base_score'] as int? ?? 10,
      minScore: json['min_score'] as int? ?? 0,
      multiplier: json['multiplier'] as int? ?? 1,
    );
  }

  factory RoomModel.fromConfig(Map<String, dynamic> config, {int currentPlayers = 0}) {
    return RoomModel(
      id: config['id'].toString(),
      name: config['name'],
      baseScore: config['base_score'],
      minScore: config['min_score'],
      maxPlayers: config['max_players'],
      multiplier: config['multiplier'],
      status: config['status'],
      currentPlayers: currentPlayers,
    );
  }

  factory RoomModel.mock({
    String? id,
    String name = '测试房间',
    int baseScore = 10,
    int currentPlayers = 2,
    String? roomCode,
  }) {
    return RoomModel(
      id: id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      baseScore: baseScore,
      minScore: 0,
      maxPlayers: 3,
      multiplier: 1,
      status: 1,
      currentPlayers: currentPlayers,
      roomCode: roomCode ?? generateRoomCode(),
      createdAt: DateTime.now(),
    );
  }

  static String generateRoomCode() {
    final random = DateTime.now().millisecondsSinceEpoch % 1000000;
    return random.toString().padLeft(6, '0');
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'room_code': roomCode,
      'host_id': hostId,
      'config_id': configId,
      'status': status,
      'max_players': maxPlayers,
      'current_players': currentPlayers,
      'created_at': createdAt?.toIso8601String(),
      'base_score': baseScore,
      'min_score': minScore,
      'multiplier': multiplier,
    };
  }
  
  /// 是否可以加入
  bool get canJoin => currentPlayers < maxPlayers && status == 0;
  
  /// 状态文本
  String get statusText {
    switch (status) {
      case 0:
        return '等待中';
      case 1:
        return '游戏中';
      case 2:
        return '已结束';
      default:
        return '未知';
    }
  }
}

class RoomConfigs {
  static final List<Map<String, dynamic>> configs = [
    {
      'id': 1,
      'name': '初级场',
      'base_score': 10,
      'min_score': 0,
      'max_players': 3,
      'multiplier': 1,
      'status': 1,
      'color': 0xFF4CAF50,
      'icon': '🌱',
      'description': '新手入门，适合练习',
    },
    {
      'id': 2,
      'name': '中级场',
      'base_score': 100,
      'min_score': 1000,
      'max_players': 3,
      'multiplier': 2,
      'status': 1,
      'color': 0xFF2196F3,
      'icon': '🎯',
      'description': '有一定基础，考验技术',
    },
    {
      'id': 3,
      'name': '高级场',
      'base_score': 1000,
      'min_score': 10000,
      'max_players': 3,
      'multiplier': 3,
      'status': 1,
      'color': 0xFF9C27B0,
      'icon': '👑',
      'description': '高手对决，刺激紧张',
    },
    {
      'id': 4,
      'name': '大师场',
      'base_score': 10000,
      'min_score': 100000,
      'max_players': 3,
      'multiplier': 5,
      'status': 1,
      'color': 0xFFFF9800,
      'icon': '🏆',
      'description': '顶尖玩家，豪赌一场',
    },
    {
      'id': 5,
      'name': '至尊场',
      'base_score': 100000,
      'min_score': 1000000,
      'max_players': 3,
      'multiplier': 10,
      'status': 1,
      'color': 0xFFF44336,
      'icon': '💎',
      'description': '至尊荣耀，一掷千金',
    },
  ];
}
