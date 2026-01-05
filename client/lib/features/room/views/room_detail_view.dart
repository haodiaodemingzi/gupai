import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../models/room_model.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../features/game/views/game_table_view.dart';

class RoomDetailView extends ConsumerWidget {
  final Map<String, dynamic> config;
  final bool isQuickStart;

  const RoomDetailView({
    super.key,
    required this.config,
    required this.isQuickStart,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final room = RoomModel.fromConfig(config);

    return Scaffold(
      appBar: AppBar(
        title: Text(config['name'] as String),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildRoomHeader(config),
                    const SizedBox(height: 24),
                    _buildRoomInfo(config),
                    const SizedBox(height: 24),
                    _buildRules(),
                    const SizedBox(height: 24),
                    _buildPlayers(),
                  ],
                ),
              ),
            ),
            _buildBottomBar(context, room, user),
          ],
        ),
      ),
    );
  }

  Widget _buildRoomHeader(Map<String, dynamic> config) {
    final color = Color(config['color'] as int);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, color.withOpacity(0.7)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: Text(
                config['icon'] as String,
                style: const TextStyle(fontSize: 40),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            config['name'] as String,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            config['description'] as String,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoomInfo(Map<String, dynamic> config) {
    final infoItems = [
      {'icon': Icons.attribution, 'label': '底分', 'value': '${config['base_score']}'},
      {'icon': Icons.people, 'label': '人数', 'value': '${config['max_players']} 人'},
      {'icon': Icons.star, 'label': '倍数', 'value': '最低 1x'},
      {'icon': Icons.security, 'label': '准入', 'value': config['min_score'] == 0 ? '无门槛' : '${config['min_score']}'},
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '房间信息',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: infoItems.map((item) {
                return Column(
                  children: [
                    Icon(item['icon'] as IconData, color: AppTheme.primaryBlue),
                    const SizedBox(height: 8),
                    Text(
                      item['value'] as String,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      item['label'] as String,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRules() {
    final rules = [
      '每局开始前需要叫地主',
      '首家出牌必须出完手里的牌',
      '炸弹和王炸可以打任意牌型',
      '逃跑扣除当前当局分数',
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Icon(Icons.gavel, color: AppTheme.primaryBlue),
                SizedBox(width: 8),
                Text(
                  '游戏规则',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...rules.map((rule) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• ', style: TextStyle(color: AppTheme.primaryBlue)),
                  Expanded(
                    child: Text(
                      rule,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayers() {
    final players = [
      {'name': '等待玩家', 'status': 'waiting', 'avatar': null},
      {'name': '等待玩家', 'status': 'waiting', 'avatar': null},
      {'name': '等待玩家', 'status': 'waiting', 'avatar': null},
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Icon(Icons.people, color: AppTheme.primaryBlue),
                SizedBox(width: 8),
                Text(
                  '当前玩家 (0/3)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: players.map((player) {
                return Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(32),
                      ),
                      child: player['avatar'] != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(32),
                              child: Image.network(
                                player['avatar'] as String,
                                fit: BoxFit.cover,
                              ),
                            )
                          : const Icon(
                              Icons.person,
                              color: Colors.grey,
                              size: 32,
                            ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      player['name'] as String,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    RoomModel room,
    dynamic user,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '底分',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '${room.baseScore}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: () {
                  _enterRoom(context, room);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  '立即进入',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _enterRoom(BuildContext context, RoomModel room) {
    final roomCode = RoomModel.generateRoomCode();
    final mockRoom = RoomModel.mock(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: room.name,
      baseScore: room.baseScore,
      currentPlayers: 1,
      roomCode: roomCode,
    );

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => GameTableView(room: mockRoom),
      ),
    );
  }
}
