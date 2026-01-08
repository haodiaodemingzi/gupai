import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../ai/services/ai_player_service.dart';
import '../../../core/theme/app_theme.dart';

/// 调试面板组件（仅在调试模式显示）
class DebugPanel extends ConsumerStatefulWidget {
  final VoidCallback onAiPlayersChanged;

  const DebugPanel({
    super.key,
    required this.onAiPlayersChanged,
  });

  @override
  ConsumerState<DebugPanel> createState() => _DebugPanelState();
}

class _DebugPanelState extends ConsumerState<DebugPanel> {
  @override
  Widget build(BuildContext context) {
    // 仅在调试模式显示
    if (!kDebugMode) {
      return const SizedBox.shrink();
    }

    return Card(
      color: Colors.orange.shade50,
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.bug_report, color: Colors.orange),
                const SizedBox(width: 8),
                const Text(
                  '调试面板',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
                const Spacer(),
                Text(
                  'AI玩家: ${AiPlayerService.getAiPlayerCount()}/2',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _aiPlayersCount < 2
                        ? _addAiPlayer
                        : null,
                    icon: const Icon(Icons.person_add),
                    label: const Text('添加AI玩家'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _aiPlayersCount > 0
                        ? _removeAiPlayer
                        : null,
                    icon: const Icon(Icons.person_remove),
                    label: const Text('移除AI'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _clearAllAi,
                icon: const Icon(Icons.clear_all),
                label: const Text('清空所有AI'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey,
                ),
              ),
            ),
            if (_aiPlayers.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                '当前AI玩家:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ..._aiPlayers.map((ai) => _buildAiPlayerItem(ai)),
            ],
          ],
        ),
      ),
    );
  }

  int get _aiPlayersCount => AiPlayerService.getAiPlayerCount();

  List<AiPlayer> get _aiPlayers => AiPlayerService.getAiPlayers();

  void _addAiPlayer() {
    if (_aiPlayersCount >= 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('最多只能添加2个AI玩家'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final ai = AiPlayerService.addAiPlayer();
    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已添加 ${ai.name}'),
        backgroundColor: Colors.green,
      ),
    );

    widget.onAiPlayersChanged();
  }

  void _removeAiPlayer() {
    if (_aiPlayers.isEmpty) return;

    final lastAi = _aiPlayers.last;
    AiPlayerService.removeAiPlayer(lastAi.id);
    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已移除 ${lastAi.name}'),
        backgroundColor: Colors.blue,
      ),
    );

    widget.onAiPlayersChanged();
  }

  void _clearAllAi() {
    AiPlayerService.clearAll();
    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('已清空所有AI玩家'),
        backgroundColor: Colors.grey,
      ),
    );

    widget.onAiPlayersChanged();
  }

  Widget _buildAiPlayerItem(AiPlayer ai) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          const Icon(Icons.android, color: Colors.blue),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ai.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'ID: ${ai.id} | 难度: ${_getDifficultyText(ai.difficulty)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<AiDifficulty>(
            icon: const Icon(Icons.settings, size: 20),
            onSelected: (difficulty) {
              AiPlayerService.setAiDifficulty(ai.id, difficulty);
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${ai.name} 难度已设置为 ${_getDifficultyText(difficulty)}'),
                  backgroundColor: Colors.blue,
                ),
              );
              widget.onAiPlayersChanged();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: AiDifficulty.easy,
                child: Text('简单'),
              ),
              const PopupMenuItem(
                value: AiDifficulty.normal,
                child: Text('普通'),
              ),
              const PopupMenuItem(
                value: AiDifficulty.hard,
                child: Text('困难'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getDifficultyText(AiDifficulty difficulty) {
    switch (difficulty) {
      case AiDifficulty.easy:
        return '简单';
      case AiDifficulty.normal:
        return '普通';
      case AiDifficulty.hard:
        return '困难';
    }
  }
}
