import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../features/room/models/room_model.dart';
import '../providers/game_provider.dart';
import '../models/poker_card.dart';
import '../models/card_type.dart';
import '../logic/poker_rules.dart';

class GameTableView extends ConsumerStatefulWidget {
  final RoomModel room;

  const GameTableView({super.key, required this.room});

  @override
  ConsumerState<GameTableView> createState() => _GameTableViewState();
}

class _GameTableViewState extends ConsumerState<GameTableView> {
  bool _showMenu = false;
  final Set<PokerCard> _selectedCards = {};

  @override
  void initState() {
    super.initState();
    // Force landscape mode
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    
    // Start game after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(gameProvider.notifier).startNewGame();
    });
  }

  @override
  void dispose() {
    // Revert to portrait mode
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
    super.dispose();
  }

  void _toggleCardSelection(PokerCard card) {
    setState(() {
      if (_selectedCards.contains(card)) {
        _selectedCards.remove(card);
      } else {
        _selectedCards.add(card);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameProvider);
    final size = MediaQuery.of(context).size;
    // Larger card size since user info is at top
    final cardWidth = size.width * 0.095; 
    final cardHeight = cardWidth * 1.4;

    // Check for game over
    if (gameState.stage == GameStage.settlement) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showSettlementDialog(context, gameState);
      });
    }

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.5,
            colors: [
              Color(0xFF2E7D32), // Lighter green center
              Color(0xFF1B5E20), // Darker green edges
            ],
          ),
        ),
        child: Stack(
          children: [
            // --- Top Bar ---
            _buildTopBar(),
            
            // --- Top Info Bar (My Info + Status + Bottom Cards) ---
            Positioned(
              top: 50,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left: My Player Info
                    _buildMyPlayerInfoCompact(gameState.players[0]),
                    
                    // Center: Status Bar + Bottom Cards
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildStatusBar(gameState),
                        const SizedBox(height: 8),
                        _buildBottomCards(gameState.landlordCards, cardWidth * 0.4, cardHeight * 0.4),
                      ],
                    ),
                    
                    // Right: Spacer for symmetry
                    const SizedBox(width: 80),
                  ],
                ),
              ),
            ),

            // --- Left Player (id=2) ---
            Positioned(
              left: 20,
              width: 120, // Give fixed width
              top: size.height * 0.22,
              child: _buildPlayerArea(gameState.players[2], cardWidth, cardHeight, isLeft: true),
            ),
            // Left Player Played Cards
            Positioned(
              left: 150,
              right: size.width * 0.5,
              top: size.height * 0.36,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _buildPlayedCardsForPlayer(gameState, 2, cardWidth * 0.8, cardHeight * 0.8),
              ),
            ),
            
            // --- Right Player (id=1) ---
            Positioned(
              right: 20,
              width: 120, // Give fixed width
              top: size.height * 0.22,
              child: _buildPlayerArea(gameState.players[1], cardWidth, cardHeight, isLeft: false),
            ),
            // Right Player Played Cards
            Positioned(
              right: 150,
              left: size.width * 0.5,
              top: size.height * 0.36,
              child: Align(
                alignment: Alignment.centerRight,
                child: _buildPlayedCardsForPlayer(gameState, 1, cardWidth * 0.8, cardHeight * 0.8),
              ),
            ),

            // --- My Played Cards (Center) ---
            Positioned(
              top: size.height * 0.55,
              left: 0,
              right: 0,
              child: Center(
                child: _buildPlayedCardsForPlayer(gameState, 0, cardWidth, cardHeight),
              ),
            ),

            // --- My Hand Cards ---
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Action indicator for player (Me)
                  if (gameState.players[0].lastAction != null && gameState.players[0].lastAction!.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        gameState.players[0].lastAction!,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: _buildMyHandArea(gameState.players[0].hand, cardWidth, cardHeight),
                  ),
                ],
              ),
            ),

            // --- Interaction Area (Buttons) ---
            // Positioned above the hand area, visible only when it's user's turn
            if (gameState.currentTurn == 0 && gameState.stage != GameStage.dealing && gameState.stage != GameStage.settlement)
              Positioned(
                bottom: cardHeight + 35,
                left: 0,
                right: 0,
                child: _buildInteractionArea(gameState),
              ),

            // --- Dealing Overlay ---
            if (gameState.stage == GameStage.dealing)
              Positioned.fill(
                child: Container(
                  color: Colors.black26,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        CircularProgressIndicator(color: Colors.white),
                        SizedBox(height: 20),
                        Text('正在发牌...', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ),

            // --- Menu Overlay ---
            if (_showMenu) _buildMenuPanel(context),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white70),
                onPressed: () => _showExitDialog(context),
              ),
              IconButton(
                icon: const Icon(Icons.menu, color: Colors.white70),
                onPressed: () => setState(() => _showMenu = !_showMenu),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomCards(List<PokerCard> cards, double width, double height) {
    if (cards.isEmpty) {
      // 显示背面
      return Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: _buildCardBack(width, height),
            )),
          ),
        ),
      );
    }
    
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: cards.map((c) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.0),
            child: _buildCard(c, width, height),
          )).toList(),
        ),
      ),
    );
  }

  // 通用的玩家区域构建 (左/右)
  Widget _buildPlayerArea(PlayerState player, double cardWidth, double cardHeight, {required bool isLeft}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildAvatar(false, isLandlord: player.isLandlord),
        const SizedBox(height: 6),
        _buildPlayerName(player.name),
        const SizedBox(height: 2),
        _buildScoreBadge('💰 ${player.score}'),
        const SizedBox(height: 4),
        _buildCardCountBadge('${player.hand.length}'),
        const SizedBox(height: 12),
        
        // 显示最后的操作或出牌（如果不是当前出牌区显示的话，这里可以显示"不出"等状态）
        if (player.lastAction != null && player.lastAction!.isNotEmpty && player.lastAction != "出牌")
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              player.lastAction!,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
          
        const SizedBox(height: 8),
        
        // Stack of card backs
        SizedBox(
          height: cardHeight * 0.6,
          width: cardWidth * 0.8,
          child: Stack(
            children: List.generate(3, (i) => Positioned(
              left: isLeft ? i * 4.0 : null,
              right: !isLeft ? i * 4.0 : null,
              top: i * 2.0,
              child: _buildCardBack(cardWidth * 0.5, cardHeight * 0.5),
            )),
          ),
        ),
      ],
    );
  }

  Widget _buildPlayerName(String name) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        name,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          shadows: [Shadow(color: Colors.black, blurRadius: 2)],
        ),
      ),
    );
  }

  Widget _buildCardCountBadge(String count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFFFD600), // Bright gold
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.black.withValues(alpha: 0.1), width: 1),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 2, offset: const Offset(0, 1)),
        ],
      ),
      child: Text(
        count,
        style: const TextStyle(
          color: Color(0xFF5D4037), // Deep brown text
          fontWeight: FontWeight.w900,
          fontSize: 14,
        ),
      ),
    );
  }

  Widget _buildScoreBadge(String score) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        score,
        style: const TextStyle(
          color: Colors.amber,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          shadows: [Shadow(color: Colors.black, blurRadius: 2)],
        ),
      ),
    );
  }

  Widget _buildMyPlayerInfo(PlayerState player) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildAvatar(true, isLandlord: player.isLandlord),
        const SizedBox(height: 6),
        _buildPlayerName(player.name),
        const SizedBox(height: 2),
        _buildScoreBadge('💰 ${player.score}'),
      ],
    );
  }

  // Compact version for top bar
  Widget _buildMyPlayerInfoCompact(PlayerState player) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black38,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildAvatar(true, isLandlord: player.isLandlord),
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPlayerName(player.name),
              const SizedBox(height: 2),
              _buildScoreBadge('💰 ${player.score}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(bool isMe, {bool isLandlord = false}) {
    return Stack(
      children: [
        Container(
          width: isMe ? 64 : 54,
          height: isMe ? 64 : 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.amber, Colors.orangeAccent],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(2), // Border width
          child: Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            child: ClipOval(
              child: Container(
                color: Colors.grey[200],
                child: Icon(Icons.person, size: isMe ? 40 : 34, color: Colors.grey[700]),
              ),
            ),
          ),
        ),
        if (isLandlord)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              child: const Text('地', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
          ),
      ],
    );
  }

  Widget _buildInteractionArea(GameState state) {
    if (state.currentTurn != 0 || state.stage == GameStage.dealing || state.stage == GameStage.settlement) {
      return const SizedBox(height: 60);
    }

    if (state.stage == GameStage.bidding) {
      return Container(
        height: 60,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildActionButton('不叫', Colors.blueGrey, () => ref.read(gameProvider.notifier).bid(0)),
            const SizedBox(width: 15),
            _buildActionButton('1分', Colors.orange, () => ref.read(gameProvider.notifier).bid(1)),
            const SizedBox(width: 15),
            _buildActionButton('2分', Colors.orange, () => ref.read(gameProvider.notifier).bid(2)),
            const SizedBox(width: 15),
            _buildActionButton('3分', Colors.red, () => ref.read(gameProvider.notifier).bid(3)),
          ],
        ),
      );
    }

    if (state.stage == GameStage.playing) {
      bool canPass = state.lastPlayerId != 0 && state.lastPlayerId != null;
      
      return Container(
        height: 60,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (canPass) ...[
              _buildActionButton('不出', Colors.blueGrey, () {
                ref.read(gameProvider.notifier).pass();
                setState(() {
                  _selectedCards.clear();
                });
              }),
              const SizedBox(width: 20),
            ],
            _buildActionButton('提示', Colors.orange, _onHint),
            const SizedBox(width: 20),
            _buildActionButton('出牌', AppTheme.primaryBlue, () {
              if (_selectedCards.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请先选择牌')));
                return;
              }
              final cards = _selectedCards.toList()..sort();
              final handType = PokerRules.analyze(cards);
              
              if (handType.type == CardType.invalid) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('无效的牌型')));
                return;
              }
              
              if (state.lastPlayerId != null && state.lastPlayerId != 0 && state.lastHandType != null) {
                if (!PokerRules.canBeat(state.lastHandType!, handType)) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('牌不够大')));
                  return;
                }
              }

              ref.read(gameProvider.notifier).playCards(cards);
              setState(() {
                _selectedCards.clear();
              });
            }),
          ],
        ),
      );
    }

    return const SizedBox(height: 60);
  }

  Widget _buildActionButton(String label, Color color, VoidCallback onPressed) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.4),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          elevation: 0, // Handled by container
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }

  Widget _buildCard(PokerCard card, double width, double height, {bool isSelected = false}) {
    final isRed = card.suit == Suit.heart || card.suit == Suit.diamond || (card.isBigJoker);
    final rankText = card.isJoker ? '' : card.toString().replaceAll(RegExp(r'[♠♥♣♦]'), '');
    
    String suitIcon = '';
    if (!card.isJoker) {
      switch (card.suit) {
        case Suit.spade: suitIcon = '♠'; break;
        case Suit.heart: suitIcon = '♥'; break;
        case Suit.club: suitIcon = '♣'; break;
        case Suit.diamond: suitIcon = '♦'; break;
        default: break;
      }
    }

    Color cardColor = isRed ? const Color(0xFFD32F2F) : const Color(0xFF212121);
    if (card.isSmallJoker) cardColor = Colors.black;

    if (card.isJoker) {
      return _buildJokerCard(width, height, 'JOKER', cardColor, isSelected: isSelected);
    }

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(width * 0.1),
        border: Border.all(
          color: isSelected ? const Color(0xFFFFC107) : const Color(0xFFD0D0D0),
          width: isSelected ? 2.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isSelected ? 0.3 : 0.15),
            blurRadius: isSelected ? 8 : 3,
            offset: Offset(0, isSelected ? 4 : 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Top-Left Rank & Suit
          Positioned(
            left: width * 0.08,
            top: width * 0.08,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rankText,
                  style: TextStyle(
                    fontSize: width * 0.38,
                    fontWeight: FontWeight.w900,
                    color: cardColor,
                    height: 1.0,
                  ),
                ),
                Text(
                  suitIcon,
                  style: TextStyle(
                    fontSize: width * 0.3,
                    color: cardColor,
                    height: 1.0,
                  ),
                ),
              ],
            ),
          ),
          
          // Center Large Suit (Faint)
          Center(
            child: Opacity(
              opacity: 0.1,
              child: Text(
                suitIcon,
                style: TextStyle(
                  fontSize: width * 0.7,
                  color: cardColor,
                ),
              ),
            ),
          ),

          // Bottom-Right Rank & Suit (Inverted)
          Positioned(
            right: width * 0.08,
            bottom: width * 0.08,
            child: RotatedBox(
              quarterTurns: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rankText,
                    style: TextStyle(
                      fontSize: width * 0.38,
                      fontWeight: FontWeight.w900,
                      color: cardColor,
                      height: 1.0,
                    ),
                  ),
                  Text(
                    suitIcon,
                    style: TextStyle(
                      fontSize: width * 0.3,
                      color: cardColor,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJokerCard(double width, double height, String text, Color color, {bool isSelected = false}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(width * 0.1),
        border: Border.all(
          color: isSelected ? const Color(0xFFFFC107) : const Color(0xFFD0D0D0),
          width: isSelected ? 2.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isSelected ? 0.3 : 0.15),
            blurRadius: isSelected ? 8 : 3,
            offset: Offset(0, isSelected ? 4 : 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Top-Left JOKER text
          Positioned(
            left: width * 0.08,
            top: width * 0.08,
            child: Column(
              children: text.split('').map((char) => Text(
                char,
                style: TextStyle(
                  fontSize: width * 0.22,
                  fontWeight: FontWeight.w900,
                  color: color,
                  height: 0.9,
                ),
              )).toList(),
            ),
          ),
          
          // Center Icon
          Center(
            child: Opacity(
              opacity: 0.1,
              child: Icon(
                Icons.emoji_people,
                size: width * 0.7,
                color: color,
              ),
            ),
          ),

          // Bottom-Right JOKER text (Inverted)
          Positioned(
            right: width * 0.08,
            bottom: width * 0.08,
            child: RotatedBox(
              quarterTurns: 2,
              child: Column(
                children: text.split('').map((char) => Text(
                  char,
                  style: TextStyle(
                    fontSize: width * 0.22,
                    fontWeight: FontWeight.w900,
                    color: color,
                    height: 0.9,
                  ),
                )).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardBack(double width, double height) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.blue[800]!,
            Colors.blue[900]!,
          ],
        ),
        borderRadius: BorderRadius.circular(width * 0.12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 4,
            offset: const Offset(1, 1),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: width * 0.7,
          height: height * 0.7,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.white.withValues(alpha: 0.1), width: 1),
            borderRadius: BorderRadius.circular(width * 0.05),
          ),
          child: Center(
            child: Icon(
              Icons.style,
              size: width * 0.4,
              color: Colors.white.withValues(alpha: 0.2),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuPanel(BuildContext context) {
    return Stack(
      children: [
        GestureDetector(
          onTap: () => setState(() => _showMenu = false),
          child: Container(
            color: Colors.black.withValues(alpha: 0.5),
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          bottom: 0,
          child: Container(
            width: 200,
            color: const Color(0xFF1B5E20),
            child: SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  const Text('菜单', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  const Divider(color: Colors.white30),
                  _buildMenuItem(Icons.settings, '设置', () {}),
                  _buildMenuItem(Icons.refresh, '重新发牌', () {
                    setState(() => _showMenu = false);
                    ref.read(gameProvider.notifier).startNewGame();
                  }),
                  _buildMenuItem(Icons.rule, '规则', () {}),
                  _buildMenuItem(Icons.chat, '快捷语', () {}),
                  const Spacer(),
                  _buildMenuItem(Icons.exit_to_app, '退出房间', () {
                    setState(() => _showMenu = false);
                    _showExitDialog(context);
                  }, color: Colors.redAccent),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMenuItem(IconData icon, String title, VoidCallback onTap, {Color color = Colors.white}) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title, style: TextStyle(color: color)),
      onTap: onTap,
    );
  }

  Widget _buildPlayedCardsForPlayer(GameState state, int playerId, double cardWidth, double cardHeight) {
    if (state.lastPlayerId != playerId || state.lastPlayedCards.isEmpty) {
      return const SizedBox.shrink();
    }
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05), width: 1),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: -cardWidth * 0.45,
        runSpacing: 8,
        children: state.lastPlayedCards.map((card) {
          return _buildCard(card, cardWidth, cardHeight);
        }).toList(),
      ),
    );
  }

  Widget _buildStatusBar(GameState state) {
    String statusText = '';
    Color statusColor = Colors.white;
    
    switch (state.stage) {
      case GameStage.idle: 
        statusText = '等待开始'; 
        break;
      case GameStage.dealing: 
        statusText = '正在发牌...'; 
        break;
      case GameStage.bidding: 
        if (state.currentTurn == 0) {
          statusText = '请叫分';
          statusColor = Colors.yellow;
        } else {
          statusText = '等待${state.currentTurn == 1 ? "下家" : "上家"}叫分';
        }
        if (state.currentBidScore > 0) {
          statusText += ' (当前${state.currentBidScore}分)';
        }
        break;
      case GameStage.playing: 
        if (state.currentTurn == 0) {
          statusText = '请出牌';
          statusColor = Colors.yellow;
        } else {
          statusText = '等待${state.currentTurn == 1 ? "下家" : "上家"}出牌';
        }
        break;
      case GameStage.settlement: 
        statusText = '对局结束'; 
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24, width: 1),
      ),
      child: Text(
        statusText,
        style: TextStyle(
          color: statusColor,
          fontSize: 16,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _buildMyHandArea(List<PokerCard> hand, double cardWidth, double cardHeight) {
    if (hand.isEmpty) return const SizedBox(height: 100);

    // Increase visible width to ensure "10" is fully visible
    // The rank+suit area takes about 45% of card width, so we need at least that much visible
    double visibleWidth = cardWidth * 0.48; // Increased from 0.35 to show "10" fully
    if (hand.length > 17) {
      visibleWidth = cardWidth * 0.40; // Still keep "10" visible even with many cards
    } else if (hand.length < 8) {
      visibleWidth = cardWidth * 0.55; // Spread out for few cards
    }
    
    final totalWidth = (hand.length - 1) * visibleWidth + cardWidth;
    
    return Container(
      height: cardHeight + 40,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Container(
            width: totalWidth,
            height: cardHeight + 35,
            child: Stack(
              clipBehavior: Clip.none,
              children: List.generate(hand.length, (index) {
                final card = hand[index];
                final isSelected = _selectedCards.contains(card);
                
                return AnimatedPositioned(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  left: index * visibleWidth,
                  bottom: isSelected ? 30 : 5,
                  width: cardWidth,
                  height: cardHeight,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _toggleCardSelection(card),
                    child: _buildCard(card, cardWidth, cardHeight, isSelected: isSelected),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  void _onHint() {
    final gameState = ref.read(gameProvider);
    final myHand = gameState.players[0].hand;
    
    // Clear current selection
    setState(() {
      _selectedCards.clear();
    });

    List<PokerCard>? hint;
    
    if (gameState.lastPlayedCards.isEmpty || gameState.lastPlayerId == 0) {
      // Free play: suggest smallest single
      if (myHand.isNotEmpty) hint = [myHand.last];
    } else {
      // Find something to beat last hand
      final targetHand = gameState.lastHandType!;
      
      // Simple logic: look for a single or pair that beats target
      if (targetHand.type == CardType.single) {
        for (int i = myHand.length - 1; i >= 0; i--) {
          if (myHand[i].rank > targetHand.value) {
            hint = [myHand[i]];
            break;
          }
        }
      } else if (targetHand.type == CardType.pair) {
        // Look for pairs
        Map<int, List<PokerCard>> groups = {};
        for (var c in myHand) {
          groups.putIfAbsent(c.rank, () => []).add(c);
        }
        for (var rank in groups.keys.toList()..sort()) {
          if (rank > targetHand.value && groups[rank]!.length >= 2) {
            hint = groups[rank]!.take(2).toList();
            break;
          }
        }
      }
    }

    if (hint != null) {
      setState(() {
        _selectedCards.addAll(hint!);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('没有比上家更大的牌了')),
      );
    }
  }

  void _showExitDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('退出房间'),
        content: const Text('确定要退出房间吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }
  
  void _showSettlementDialog(BuildContext context, GameState state) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('游戏结束'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('胜负结算', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            // 简单显示赢家，因为没做具体分数计算
            Text('${state.players.firstWhere((p) => p.hand.isEmpty).name} 获胜!'),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              ref.read(gameProvider.notifier).startNewGame();
            },
            child: const Text('再来一局'),
          ),
        ],
      ),
    );
  }
}
