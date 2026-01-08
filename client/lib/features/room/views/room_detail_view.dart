import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../models/room_model.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../features/game/views/game_table_view.dart';
import '../../../features/debug/widgets/debug_panel.dart';
import '../../../features/ai/services/ai_player_service.dart';

class RoomDetailView extends ConsumerWidget {
  final Map<String, dynamic> config;
  final bool isQuickStart;

  const RoomDetailView({
    super.key,
    required this.config,
    required this.isQuickStart,
  });

  void _onAiPlayersChanged() {
    // 触发重建以更新玩家列表
  }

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
                    const SizedBox(height: 16),
                    // 调试面板
                    DebugPanel(onAiPlayersChanged: _onAiPlayersChanged),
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
    // 获取AI玩家列表
    final aiPlayers = AiPlayerService.getAiPlayers();
    final totalPlayers = 1 + aiPlayers.length; // 1个真人 + AI玩家

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.people, color: AppTheme.primaryBlue),
                const SizedBox(width: 8),
                Text(
                  '当前玩家 ($totalPlayers/3)',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (aiPlayers.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '含 ${aiPlayers.length} 个AI',
                      style: TextStyle(
                        color: Colors.blue.shade700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // 玩家位置 0: 我
                _buildPlayerSlot(
                  name: '我',
                  isAi: false,
                  avatar: null,
                ),
                // 玩家位置 1: AI玩家1或等待
                if (aiPlayers.length > 0)
                  _buildPlayerSlot(
                    name: aiPlayers[0].name,
                    isAi: true,
                    avatar: null,
                  )
                else
                  _buildPlayerSlot(
                    name: '等待玩家',
                    isAi: false,
                    avatar: null,
                  ),
                // 玩家位置 2: AI玩家2或等待
                if (aiPlayers.length > 1)
                  _buildPlayerSlot(
                    name: aiPlayers[1].name,
                    isAi: true,
                    avatar: null,
                  )
                else
                  _buildPlayerSlot(
                    name: '等待玩家',
                    isAi: false,
                    avatar: null,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerSlot({
    required String name,
    required bool isAi,
    dynamic avatar,
  }) {
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: isAi ? Colors.blue.shade100 : Colors.grey[200],
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: isAi ? Colors.blue : Colors.grey,
              width: 2,
            ),
          ),
          child: Stack(
            children: [
              Center(
                child: Icon(
                  Icons.person,
                  color: isAi ? Colors.blue.shade700 : Colors.grey,
                  size: 32,
                ),
              ),
              if (isAi)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.orange,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.android,
                      size: 12,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          name,
          style: TextStyle(
            color: isAi ? Colors.blue.shade700 : Colors.grey[600],
            fontSize: 12,
            fontWeight: isAi ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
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
    final aiPlayers = AiPlayerService.getAiPlayers();

    final mockRoom = RoomModel.mock(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: room.name,
      baseScore: room.baseScore,
      currentPlayers: 1 + aiPlayers.length,
      roomCode: roomCode,
    );

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => GameTableView(
          room: mockRoom,
          aiPlayers: aiPlayers,
        ),
      ),
    );
  }
}
