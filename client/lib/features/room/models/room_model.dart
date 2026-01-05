class RoomModel {
  final String id;
  final String name;
  final int baseScore;
  final int minScore;
  final int maxPlayers;
  final int multiplier;
  final int status;
  final int currentPlayers;
  final String? roomCode;

  RoomModel({
    required this.id,
    required this.name,
    required this.baseScore,
    required this.minScore,
    required this.maxPlayers,
    required this.multiplier,
    required this.status,
    this.currentPlayers = 0,
    this.roomCode,
  });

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
      'base_score': baseScore,
      'min_score': minScore,
      'max_players': maxPlayers,
      'multiplier': multiplier,
      'status': status,
      'current_players': currentPlayers,
      'room_code': roomCode,
    };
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
