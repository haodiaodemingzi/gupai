import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/theme/app_theme.dart';
import '../../../features/ai/services/ai_player_service.dart';
import '../models/room_model.dart';
import '../services/room_service.dart';
import 'create_room_view.dart';
import 'room_search_view.dart';
import 'room_detail_view.dart';
import '../../../features/game/views/game_table_view.dart';

class RoomListView extends StatefulWidget {
  const RoomListView({super.key});

  @override
  State<RoomListView> createState() => _RoomListViewState();
}

class _RoomListViewState extends State<RoomListView> {
  List<RoomModel> _rooms = [];
  bool _isLoading = false;
  bool _isSoloMode = false;

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 检查是否是单机模式
    // 在 didChangeDependencies 中可以安全地访问 ModalRoute
    _isSoloMode = ModalRoute.of(context)?.settings.arguments == 'solo';
  }

  Future<void> _loadRooms() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final service = RoomService(ApiClient(prefs), prefs);
      final rooms = await service.getWaitingRooms();

      if (mounted) {
        setState(() {
          _rooms = rooms;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('斗地主'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadRooms,
            tooltip: '刷新房间列表',
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              _buildQuickActions(),
              const SizedBox(height: 20),
              _buildRoomList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final isSolo = _isSoloMode;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isSolo
              ? [Colors.orange, Color(0xFFFFB74D)]
              : [AppTheme.primaryBlue, Color(0xFF64B5F6)],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.casino, color: Colors.white, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isSolo ? '单机模式 - 与AI对战' : '斗地主 - 经典三人对战',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (isSolo)
                  const Text(
                    '自动匹配2个AI玩家',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    if (_isSoloMode) {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: _startQuickGame,
              icon: const Icon(Icons.bolt),
              label: const Text('快速开始'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
              },
              icon: const Icon(Icons.arrow_back),
              label: const Text('返回'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        _buildActionButton(
          icon: Icons.add_circle_outline,
          title: '创建房间',
          color: AppTheme.primaryBlue,
          onTap: () {
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const CreateRoomView()))
                .then((_) => _loadRooms());
          },
        ),
        const SizedBox(width: 12),
        _buildActionButton(
          icon: Icons.login,
          title: '加入房间',
          color: Colors.green,
          onTap: () => _showJoinDialog(),
        ),
        const SizedBox(width: 12),
        _buildActionButton(
          icon: Icons.search,
          title: '搜索房间',
          color: Colors.orange,
          onTap: () {
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const RoomSearchView()))
                .then((_) => _loadRooms());
          },
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 24),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildRoomList() {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '等待中的房间',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${_rooms.length} 个',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_isLoading)
            const Expanded(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_rooms.isEmpty)
            const Expanded(
              child: Center(
                child: Text(
                  '暂无等待中的房间\n点击"创建房间"开始游戏',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            Expanded(
              child: ListView(
                children: _rooms.map((room) {
                  return _buildRoomCard(room);
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRoomCard(RoomModel room) {
    final color = AppTheme.primaryBlue;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => _joinRoom(room.roomCode),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    room.roomCode,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${room.currentPlayers}/${room.maxPlayers}人 | 底分${room.baseScore}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  '加入',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showJoinDialog() {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('加入房间'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: '输入6位房间号',
            border: OutlineInputBorder(),
          ),
          keyboardType: TextInputType.number,
          maxLength: 6,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.length == 6) {
                Navigator.pop(context);
                _joinRoom(controller.text.trim());
              }
            },
            child: const Text('加入'),
          ),
        ],
      ),
    );
  }

  Future<void> _joinRoom(String roomCode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final service = RoomService(ApiClient(prefs), prefs);
      final room = await service.getRoomByCode(roomCode);

      if (room == null) {
        throw Exception('房间不存在');
      }

      if (!room.canJoin) {
        throw Exception(room.statusText);
      }

      if (!mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => RoomDetailView(
            config: RoomConfigs.configs.firstWhere(
              (c) => c['id'] == room.configId,
              orElse: () => RoomConfigs.configs[0],
            ),
            isQuickStart: false,
          ),
        ),
      ).then((_) => _loadRooms());
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('加入失败: $e')),
      );
    }
  }

  void _startQuickGame() {
    // 创建包含2个AI玩家的房间
    AiPlayerService.clearAll();
    AiPlayerService.generateForRoom(
      RoomModel.mock(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: '单机模式',
        baseScore: 10,
        currentPlayers: 1,
      ),
      count: 2,
    );

    final roomCode = RoomModel.generateRoomCode();
    final mockRoom = RoomModel.mock(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: '单机模式 - 与AI对战',
      baseScore: 10,
      currentPlayers: 3,
      roomCode: roomCode,
    );

    final aiPlayers = AiPlayerService.getAiPlayers();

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
