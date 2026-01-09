import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 积分详情对话框
class ScoreDetailDialog extends ConsumerStatefulWidget {
  final List<PlayerScoreResult> scores;
  final int totalMultiplier;
  final int bombCount;
  final int rocketCount;

  const ScoreDetailDialog({
    Key? key,
    required this.scores,
    required this.totalMultiplier,
    required this.bombCount,
    required this.rocketCount,
  }) : super(key: key);

  @override
  ConsumerState<ScoreDetailDialog> createState() => _ScoreDetailDialogState();
}

class _ScoreDetailDialogState extends ConsumerState<ScoreDetailDialog> {
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenWidth < 400;
    final isPortrait = screenHeight > screenWidth;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      child: SafeArea(
        child: Container(
          width: isSmallScreen ? screenWidth * 0.6 : (isPortrait ? screenWidth * 0.65 : screenWidth * 0.75),
          padding: EdgeInsets.all(isSmallScreen ? 8 : 10),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: screenHeight * 0.7,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 标题
                  Text(
                    '积分结算',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: isSmallScreen ? 14 : 16,
                    ),
                  ),
                  SizedBox(height: isSmallScreen ? 6 : 8),

                  // 倍数统计
                  _buildMultiplierInfo(context, isSmallScreen),
                  SizedBox(height: isSmallScreen ? 6 : 8),

                  // 分割线
                  const Divider(height: 1),
                  SizedBox(height: isSmallScreen ? 6 : 8),

                  // 玩家得分
                  _buildPlayerScores(context, isSmallScreen),
                  SizedBox(height: isSmallScreen ? 6 : 8),

                  // 关闭按钮
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      minimumSize: Size(double.infinity, isSmallScreen ? 28 : 32),
                      padding: EdgeInsets.symmetric(vertical: isSmallScreen ? 3 : 4),
                    ),
                    child: const Text('确定'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMultiplierInfo(BuildContext context, bool isSmallScreen) {
    return Container(
      padding: EdgeInsets.all(isSmallScreen ? 6 : 8),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.trending_up,
                color: Colors.blue.shade700,
                size: isSmallScreen ? 12 : 14,
              ),
              SizedBox(width: isSmallScreen ? 3 : 4),
              Text(
                '倍数统计',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade700,
                  fontSize: isSmallScreen ? 10 : 12,
                ),
              ),
            ],
          ),
          SizedBox(height: isSmallScreen ? 4 : 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMultiplierItem(
                context,
                '总倍数',
                '${widget.totalMultiplier}x',
                Colors.orange,
                isSmallScreen,
              ),
              _buildMultiplierItem(
                context,
                '炸弹',
                '${widget.bombCount}个',
                Colors.red,
                isSmallScreen,
              ),
              _buildMultiplierItem(
                context,
                '火箭',
                '${widget.rocketCount}个',
                Colors.purple,
                isSmallScreen,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMultiplierItem(
    BuildContext context,
    String label,
    String value,
    Color color,
    bool isSmallScreen,
  ) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
            fontSize: isSmallScreen ? 10 : 12,
          ),
        ),
        SizedBox(height: isSmallScreen ? 1 : 2),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.grey.shade600,
            fontSize: isSmallScreen ? 8 : 9,
          ),
        ),
      ],
    );
  }

  Widget _buildPlayerScores(BuildContext context, bool isSmallScreen) {
    return Column(
      children: widget.scores.asMap().entries.map((entry) {
        final index = entry.key;
        final score = entry.value;
        final isWinner = score.isWinner;
        final scoreChange = score.scoreChange;
        final isPositive = scoreChange > 0;

        return Container(
          margin: EdgeInsets.only(bottom: isSmallScreen ? 4 : 6),
          padding: EdgeInsets.all(isSmallScreen ? 6 : 8),
          decoration: BoxDecoration(
            color: isWinner ? Colors.green.shade50 : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: isWinner ? Colors.green.shade200 : Colors.grey.shade300,
            ),
          ),
          child: Row(
            children: [
              // 玩家头像
              CircleAvatar(
                radius: isSmallScreen ? 12 : 14,
                backgroundColor: isWinner ? Colors.green.shade400 : Colors.grey.shade400,
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: isSmallScreen ? 8 : 10,
                  ),
                ),
              ),
              SizedBox(width: isSmallScreen ? 6 : 8),

              // 玩家信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          score.nickname,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: isSmallScreen ? 10 : 12,
                          ),
                        ),
                        if (isWinner) ...[
                          SizedBox(width: isSmallScreen ? 3 : 4),
                          Icon(
                            Icons.emoji_events,
                            color: Colors.amber.shade600,
                            size: isSmallScreen ? 10 : 12,
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: isSmallScreen ? 1 : 2),
                    Text(
                      isWinner ? '胜利' : '失败',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade600,
                        fontSize: isSmallScreen ? 8 : 10,
                      ),
                    ),
                  ],
                ),
              ),

              // 得分
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${isPositive ? '+' : ''}$scoreChange',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isPositive ? Colors.green : Colors.red,
                      fontSize: isSmallScreen ? 10 : 12,
                    ),
                  ),
                  SizedBox(height: isSmallScreen ? 1 : 2),
                  Text(
                    '积分',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade600,
                      fontSize: isSmallScreen ? 7 : 9,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

/// 玩家得分结果
class PlayerScoreResult {
  final String playerId;
  final String nickname;
  final bool isWinner;
  final int scoreChange;

  PlayerScoreResult({
    required this.playerId,
    required this.nickname,
    required this.isWinner,
    required this.scoreChange,
  });
}
