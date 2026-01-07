class UserModel {
  final String id;
  final String phone;
  final String nickname;
  final String avatar;
  final int coins;
  final int gems;
  final int vipLevel;
  final DateTime createdAt;

  UserModel({
    required this.id,
    required this.phone,
    required this.nickname,
    required this.avatar,
    required this.coins,
    required this.gems,
    required this.vipLevel,
    required this.createdAt,
  });

  factory UserModel.mock() {
    return UserModel(
      id: 'mock_user_1',
      phone: '13800138000',
      nickname: '测试玩家',
      avatar: 'https://api.dicebear.com/7.x/avataaars/svg?seed=mock',
      coins: 10000,
      gems: 100,
      vipLevel: 1,
      createdAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'phone': phone,
      'nickname': nickname,
      'avatar': avatar,
      'coins': coins,
      'gems': gems,
      'vipLevel': vipLevel,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      nickname: json['nickname']?.toString() ?? '未知玩家',
      avatar: json['avatar_url']?.toString() ?? json['avatar']?.toString() ?? '',
      coins: (json['coins'] as num?)?.toInt() ?? 0,
      gems: (json['gems'] as num?)?.toInt() ?? 0,
      vipLevel: (json['vipLevel'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  UserModel copyWith({
    String? id,
    String? phone,
    String? nickname,
    String? avatar,
    int? coins,
    int? gems,
    int? vipLevel,
    DateTime? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      phone: phone ?? this.phone,
      nickname: nickname ?? this.nickname,
      avatar: avatar ?? this.avatar,
      coins: coins ?? this.coins,
      gems: gems ?? this.gems,
      vipLevel: vipLevel ?? this.vipLevel,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
