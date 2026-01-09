import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import '../models/poker_card.dart';
import '../models/card_type.dart';
import '../logic/poker_rules.dart';
import '../../ai/services/ai_player_service.dart';
import '../services/game_sync_service.dart';
import 'dart:math';

/// 游戏阶段枚举（同步后端GamePhase）
enum GamePhase {
  waiting,    // 等待中
  bidding,    // 叫地主
  playing,    // 出牌中
  finished,   // 已结束
}

enum GameStage {
  idle,       // 未开始
  dealing,    // 发牌中 (动画阶段)
  bidding,    // 叫地主
  playing,    // 出牌中
  settlement, // 结算
}

class PlayerState {
  final int id; // 0=Me, 1=Right, 2=Left (UI位置) - 实际逻辑通常是 0,1,2 顺时针
  // 让我们定义: 0=我, 1=下家(右边), 2=上家(左边)
  final String name;
  final List<PokerCard> hand;
  final int score;
  final bool isLandlord;
  final String? lastAction; // "叫地主", "不叫", "不出" 等提示语

  const PlayerState({
    required this.id,
    required this.name,
    required this.hand,
    this.score = 0,
    this.isLandlord = false,
    this.lastAction,
  });

  PlayerState copyWith({
    String? name,
    List<PokerCard>? hand,
    int? score,
    bool? isLandlord,
    String? lastAction,
    bool clearAction = false,
  }) {
    return PlayerState(
      id: id,
      name: name ?? this.name,
      hand: hand ?? this.hand,
      score: score ?? this.score,
      isLandlord: isLandlord ?? this.isLandlord,
      lastAction: clearAction ? null : (lastAction ?? this.lastAction),
    );
  }
}

class GameState {
  final GameStage stage;
  final List<PlayerState> players;
  final List<PokerCard> landlordCards; // 底牌
  final int currentTurn; // 当前行动的玩家 ID (0, 1, 2)
  final int? landlordId; // 地主 ID
  final HandType? lastHandType; // 上一手牌的类型
  final List<PokerCard> lastPlayedCards; // 上一手出的具体牌
  final int? lastPlayerId; // 谁出的上一手牌
  final int currentBidScore; // 当前叫分 (0, 1, 2, 3)
  final int bidCount; // 已叫分人数
  final int firstBidder; // 第一个叫分的人
  final int? bombCount; // 炸弹数量
  final int? rocketCount; // 火箭数量
  final int? totalMultiplier; // 总倍数

  const GameState({
    required this.stage,
    required this.players,
    this.landlordCards = const [],
    this.currentTurn = 0,
    this.landlordId,
    this.lastHandType,
    this.lastPlayedCards = const [],
    this.lastPlayerId,
    this.currentBidScore = 0,
    this.bidCount = 0,
    this.firstBidder = 0,
    this.bombCount,
    this.rocketCount,
    this.totalMultiplier,
  });

  static GameState initial() {
    return GameState(
      stage: GameStage.idle,
      players: [
        const PlayerState(id: 0, name: "我", hand: [], score: 1000),
        const PlayerState(id: 1, name: "下家", hand: [], score: 1000),
        const PlayerState(id: 2, name: "上家", hand: [], score: 1000),
      ],
    );
  }

  GameState copyWith({
    GameStage? stage,
    List<PlayerState>? players,
    List<PokerCard>? landlordCards,
    int? currentTurn,
    int? landlordId,
    HandType? lastHandType,
    List<PokerCard>? lastPlayedCards,
    int? lastPlayerId,
    int? currentBidScore,
    int? bidCount,
    int? firstBidder,
    bool clearLastPlay = false,
    int? bombCount,
    int? rocketCount,
    int? totalMultiplier,
  }) {
    return GameState(
      stage: stage ?? this.stage,
      players: players ?? this.players,
      landlordCards: landlordCards ?? this.landlordCards,
      currentTurn: currentTurn ?? this.currentTurn,
      landlordId: landlordId ?? this.landlordId,
      lastHandType: clearLastPlay ? null : (lastHandType ?? this.lastHandType),
      lastPlayedCards: clearLastPlay ? const [] : (lastPlayedCards ?? this.lastPlayedCards),
      lastPlayerId: clearLastPlay ? null : (lastPlayerId ?? this.lastPlayerId),
      currentBidScore: currentBidScore ?? this.currentBidScore,
      bidCount: bidCount ?? this.bidCount,
      firstBidder: firstBidder ?? this.firstBidder,
      bombCount: bombCount ?? this.bombCount,
      rocketCount: rocketCount ?? this.rocketCount,
      totalMultiplier: totalMultiplier ?? this.totalMultiplier,
    );
  }
}

class GameController extends StateNotifier<GameState> {
  GameController() : super(GameState.initial());

  /// 当前玩家ID（简化版，实际应用中应该是当前登录用户）
  int? get currentPlayerId => 0; // 假设当前用户ID为0

  /// 当前玩家手牌
  List<PokerCard>? get currentPlayerHand {
    if (state.players.isEmpty) return null;
    return state.players[0].hand;
  }

  /// 上一手出牌
  ({List<PokerCard> cards, HandType type, int playerId})? get lastPlay {
    if (state.lastPlayerId == null) return null;
    return (
      cards: state.lastPlayedCards,
      type: state.lastHandType ?? const HandType(type: CardType.single, value: 0, count: 1),
      playerId: state.lastPlayerId!,
    );
  }

  /// 更新手牌
  void updateHandCards(List<PokerCard> handCards) {
    final updatedPlayers = List<PlayerState>.from(state.players);
    if (updatedPlayers.isNotEmpty) {
      updatedPlayers[0] = updatedPlayers[0].copyWith(hand: handCards);
      state = state.copyWith(players: updatedPlayers);
    }
  }

  /// 更新底牌
  void updateBottomCards(List<PokerCard> bottomCards) {
    state = state.copyWith(landlordCards: bottomCards);
  }

  /// 设置游戏阶段
  void setGamePhase(GamePhase phase) {
    // Map GamePhase to GameStage
    GameStage stage;
    switch (phase) {
      case GamePhase.waiting:
        stage = GameStage.idle;
        break;
      case GamePhase.bidding:
        stage = GameStage.bidding;
        break;
      case GamePhase.playing:
        stage = GameStage.playing;
        break;
      case GamePhase.finished:
        stage = GameStage.settlement;
        break;
    }
    state = state.copyWith(stage: stage);
  }

  /// 设置地主
  void setLandlord(String landlordId) {
    final landlordIndex = int.tryParse(landlordId) ?? 0;
    final updatedPlayers = List<PlayerState>.from(state.players);
    for (int i = 0; i < updatedPlayers.length; i++) {
      updatedPlayers[i] = updatedPlayers[i].copyWith(isLandlord: i == landlordIndex);
    }
    state = state.copyWith(
      players: updatedPlayers,
      landlordId: landlordIndex,
    );
  }

  /// 添加地主牌
  void addLandlordCards(List<PokerCard> cards) {
    final updatedPlayers = List<PlayerState>.from(state.players);
    final landlordIndex = state.landlordId ?? 0;
    if (landlordIndex < updatedPlayers.length) {
      final landlord = updatedPlayers[landlordIndex];
      final newHand = [...landlord.hand, ...cards]..sort();
      updatedPlayers[landlordIndex] = landlord.copyWith(hand: newHand);
      state = state.copyWith(players: updatedPlayers);
    }
  }

  /// 设置当前回合
  void setCurrentTurn(String? playerId) {
    final playerIndex = playerId != null ? int.tryParse(playerId) ?? 0 : 0;
    state = state.copyWith(currentTurn: playerIndex);
  }

  /// 更新上一手牌
  void updateLastPlay(String? playerId, List<PokerCard> cards, HandType cardType) {
    final playerIndex = playerId != null ? int.tryParse(playerId) ?? 0 : 0;
    state = state.copyWith(
      lastPlayerId: playerIndex,
      lastPlayedCards: cards,
      lastHandType: cardType,
    );
  }

  /// 开始新游戏（带玩家名称）
  Future<void> startNewGameWithPlayerNames(List<String> playerNames) async {
    // 1. 重置状态，使用自定义玩家名称
    final playerStates = <PlayerState>[];
    for (int i = 0; i < 3; i++) {
      playerStates.add(PlayerState(
        id: i,
        name: playerNames[i] ?? ['我', '下家', '上家'][i],
        hand: [],
        score: 1000,
      ));
    }

    state = GameState(
      stage: GameStage.dealing,
      players: playerStates,
    );

    // 2. 洗牌
    final deck = PokerCard.createDeck();
    deck.shuffle();

    // 3. 准备发牌
    final bottomCards = deck.sublist(deck.length - 3);
    final playDeck = deck.sublist(0, deck.length - 3);

    final p0 = <PokerCard>[];
    final p1 = <PokerCard>[];
    final p2 = <PokerCard>[];

    // 模拟逐张发牌过程
    for (int i = 0; i < playDeck.length; i++) {
      if (i % 3 == 0) {
        p0.add(playDeck[i]);
      } else if (i % 3 == 1) {
        p1.add(playDeck[i]);
      } else {
        p2.add(playDeck[i]);
      }

      // 每发几张牌更新一次状态，产生动画感
      if (i % 6 == 5 || i == playDeck.length - 1) {
        final currentP0 = List<PokerCard>.from(p0)..sort();
        final currentP1 = List<PokerCard>.from(p1)..sort();
        final currentP2 = List<PokerCard>.from(p2)..sort();

        state = state.copyWith(
          players: [
            state.players[0].copyWith(hand: currentP0),
            state.players[1].copyWith(hand: currentP1),
            state.players[2].copyWith(hand: currentP2),
          ],
        );
        await Future.delayed(const Duration(milliseconds: 150));
      }
    }

    // 4. 进入叫地主阶段
    final firstBidder = Random().nextInt(3);
    state = state.copyWith(
      landlordCards: bottomCards,
      stage: GameStage.bidding,
      currentTurn: firstBidder,
      currentBidScore: 0,
      bidCount: 0,
      firstBidder: firstBidder,
    );

    _checkAiTurn();
  }

  /// 开始新游戏
  Future<void> startNewGame() async {
    // 1. 重置状态
    state = GameState.initial().copyWith(stage: GameStage.dealing);
    
    // 2. 洗牌
    final deck = PokerCard.createDeck();
    deck.shuffle();
    
    // 3. 准备发牌
    final bottomCards = deck.sublist(deck.length - 3);
    final playDeck = deck.sublist(0, deck.length - 3);
    
    final p0 = <PokerCard>[];
    final p1 = <PokerCard>[];
    final p2 = <PokerCard>[];
    
    // 模拟逐张发牌过程
    for (int i = 0; i < playDeck.length; i++) {
      if (i % 3 == 0) {
        p0.add(playDeck[i]);
      } else if (i % 3 == 1) {
        p1.add(playDeck[i]);
      } else {
        p2.add(playDeck[i]);
      }
      
      // 每发几张牌更新一次状态，产生动画感
      if (i % 6 == 5 || i == playDeck.length - 1) {
        final currentP0 = List<PokerCard>.from(p0)..sort();
        final currentP1 = List<PokerCard>.from(p1)..sort();
        final currentP2 = List<PokerCard>.from(p2)..sort();
        
        state = state.copyWith(
          players: [
            state.players[0].copyWith(hand: currentP0),
            state.players[1].copyWith(hand: currentP1),
            state.players[2].copyWith(hand: currentP2),
          ],
        );
        await Future.delayed(const Duration(milliseconds: 150));
      }
    }
    
    // 4. 进入叫地主阶段
    final firstBidder = Random().nextInt(3);
    state = state.copyWith(
      landlordCards: bottomCards,
      stage: GameStage.bidding,
      currentTurn: firstBidder,
      currentBidScore: 0,
      bidCount: 0,
      firstBidder: firstBidder,
    );
    
    _checkAiTurn();
  }

  /// 叫地主 (score: 1, 2, 3. 0 表示不叫)
  Future<void> bid(int score) async {
    if (state.stage != GameStage.bidding) return;

    final currentPlayerId = state.currentTurn;
    final newBidCount = state.bidCount + 1;
    
    debugPrint('Player $currentPlayerId bids $score (bid #$newBidCount)');

    // 更新玩家动作显示
    final updatedPlayers = List<PlayerState>.from(state.players);
    updatedPlayers[currentPlayerId] = updatedPlayers[currentPlayerId].copyWith(
      lastAction: score > 0 ? "$score分" : "不叫",
    );
    
    int? newLandlordId = state.landlordId;
    int newBidScore = state.currentBidScore;
    
    if (score > state.currentBidScore) {
      newBidScore = score;
      newLandlordId = currentPlayerId;
    }
    
    state = state.copyWith(
      players: updatedPlayers,
      currentBidScore: newBidScore,
      landlordId: newLandlordId,
      bidCount: newBidCount,
    );
    
    // 叫3分直接成为地主
    if (score == 3) {
      _setLandlord(currentPlayerId);
      return;
    }
    
    // 每人叫一次，3人叫完后结束
    if (newBidCount >= 3) {
      // 所有人都叫过了
      if (newLandlordId != null) {
        // 有人叫过分，最高分的成为地主
        _setLandlord(newLandlordId);
      } else {
        // 都不叫，重新发牌
        debugPrint('No one bid, restarting game...');
        startNewGame();
      }
      return;
    }
    
    // 切换到下一家
    int nextTurn = (state.currentTurn + 1) % 3;
    state = state.copyWith(currentTurn: nextTurn);
    
    _checkAiTurn();
  }
  
  void _setLandlord(int landlordId) {
    debugPrint('Landlord is $landlordId');
    // 1. 把底牌给地主
    final updatedPlayers = List<PlayerState>.from(state.players);
    final landlord = updatedPlayers[landlordId];
    final newHand = [...landlord.hand, ...state.landlordCards];
    newHand.sort();
    
    updatedPlayers[landlordId] = landlord.copyWith(
      hand: newHand,
      isLandlord: true,
      lastAction: "我是地主",
    );
    
    state = state.copyWith(
      stage: GameStage.playing,
      players: updatedPlayers,
      landlordId: landlordId,
      currentTurn: landlordId, // 地主先出牌
      lastHandType: null,
      lastPlayedCards: [],
      lastPlayerId: null,
    );
    
    _checkAiTurn();
  }

  /// 出牌
  Future<void> playCards(List<PokerCard> cards) async {
    if (state.stage != GameStage.playing) return;
    
    final playerId = state.currentTurn;
    debugPrint('Player $playerId plays ${cards.length} cards: $cards');
    
    // 1. 验证牌型
    final handType = PokerRules.analyze(cards);
    if (handType.type == CardType.invalid) {
      debugPrint('Invalid hand type');
      return; // UI层应该阻止，这里是双保险
    }
    
    // 2. 验证是否管得住
    if (state.lastPlayerId != null && state.lastPlayerId != playerId) {
      // 只有当不是自己连续出牌时才需要管
      if (state.lastHandType != null && !PokerRules.canBeat(state.lastHandType!, handType)) {
        debugPrint('Cannot beat last hand');
        return;
      }
    }
    
    // 3. 执行出牌
    final updatedPlayers = List<PlayerState>.from(state.players);
    final player = updatedPlayers[playerId];
    
    // 从手牌移除
    final newHand = List<PokerCard>.from(player.hand);
    for (var c in cards) {
      newHand.remove(c); // 需要 PokerCard 实现 ==
    }
    
    updatedPlayers[playerId] = player.copyWith(
      hand: newHand,
      lastAction: "出牌", // 也可以显示具体牌型
    );
    
    // 4. 更新状态
    state = state.copyWith(
      players: updatedPlayers,
      lastHandType: handType,
      lastPlayedCards: cards,
      lastPlayerId: playerId,
      currentTurn: (playerId + 1) % 3,
    );
    
    // 5. 检查胜利
    if (newHand.isEmpty) {
      _endGame(playerId);
      return;
    }
    
    _checkAiTurn();
  }

  /// 不出
  Future<void> pass() async {
    if (state.stage != GameStage.playing) return;
    
    // 如果上一手是自己出的，不能不出（必须出牌）
    if (state.lastPlayerId == state.currentTurn) {
      debugPrint('Must play cards');
      return;
    }
    
    final playerId = state.currentTurn;
    final updatedPlayers = List<PlayerState>.from(state.players);
    updatedPlayers[playerId] = updatedPlayers[playerId].copyWith(lastAction: "不出");
    
    state = state.copyWith(
      players: updatedPlayers,
      currentTurn: (playerId + 1) % 3,
    );
    
    // 如果下家也是刚才出牌的人（即转了一圈没人要），清除上一手牌
    if (state.currentTurn == state.lastPlayerId) {
       state = state.copyWith(
         clearLastPlay: true, // 清除桌面上的牌显示
       );
       // 同时也应该把所有玩家的 lastAction 清一下吗？
       // 保持"不出"显示一会也行。
    }
    
    _checkAiTurn();
  }
  
  void _endGame(int winnerId) {
    state = state.copyWith(stage: GameStage.settlement);
    debugPrint('Game Over! Winner: $winnerId');
    // 计算积分变化（简化版）
    _calculateScores(winnerId);
  }

  /// 计算积分
  void _calculateScores(int winnerId) {
    final updatedPlayers = List<PlayerState>.from(state.players);

    // 基础分数（简化版，实际应该根据倍数计算）
    final baseScore = 10;

    for (int i = 0; i < updatedPlayers.length; i++) {
      final player = updatedPlayers[i];
      final isWinner = (i == winnerId);
      final scoreChange = isWinner ? baseScore : -baseScore;
      final newScore = player.score + scoreChange;

      updatedPlayers[i] = player.copyWith(score: newScore);
    }

    state = state.copyWith(players: updatedPlayers);
  }

  /// 更新积分（从WebSocket接收）
  void updateScores(
    List<ScoreResult> scoreResults, [
    int? bombCount = 0,
    int? rocketCount = 0,
    int? totalMultiplier = 1,
  ]) {
    final updatedPlayers = List<PlayerState>.from(state.players);

    for (final scoreResult in scoreResults) {
      // 查找对应的玩家（这里需要根据playerId匹配，实际应用中可能需要映射）
      for (int i = 0; i < updatedPlayers.length; i++) {
        final player = updatedPlayers[i];
        // 如果昵称匹配，更新分数
        if (player.name == scoreResult.nickname) {
          final newScore = player.score + scoreResult.scoreChange;
          updatedPlayers[i] = player.copyWith(score: newScore);
          break;
        }
      }
    }

    state = state.copyWith(
      players: updatedPlayers,
      bombCount: bombCount,
      rocketCount: rocketCount,
      totalMultiplier: totalMultiplier,
    );
    debugPrint('Scores updated: $scoreResults, 倍数: $totalMultiplier, 炸弹: $bombCount, 火箭: $rocketCount');
  }

  /// AI 逻辑
  Future<void> _checkAiTurn() async {
    final turn = state.currentTurn;
    if (turn == 0) return; // 轮到我，不处理
    if (state.stage == GameStage.settlement) return;

    debugPrint('AI turn: $turn');

    // 获取AI难度
    AiDifficulty difficulty = AiDifficulty.normal;
    if (AiPlayerService.isAiPlayer(turn)) {
      difficulty = AiPlayerService.getAiDifficulty(turn);
    }

    // 模拟思考时间（根据难度调整）
    int thinkTime = 1500;
    if (difficulty == AiDifficulty.easy) {
      thinkTime = 1000;
    } else if (difficulty == AiDifficulty.hard) {
      thinkTime = 2000;
    }
    await Future.delayed(Duration(milliseconds: thinkTime));

    // 如果状态变了（比如被重置），停止
    if (state.currentTurn != turn) return;

    if (state.stage == GameStage.bidding) {
      _makeAiBid(turn, difficulty);
    } else if (state.stage == GameStage.playing) {
      _makeAiPlay(turn, difficulty);
    }
  }

  void _makeAiBid(int aiId, AiDifficulty difficulty) {
    final hand = state.players[aiId].hand;
    final hasHighCards = hand.where((c) => c.rank >= 14).length; // A, 2, 大小王
    final hasGoodCards = hand.where((c) => c.rank >= 12).length; // K, A, 2, 大小王

    int score = 0;
    final r = Random().nextInt(100);

    switch (difficulty) {
      case AiDifficulty.easy:
        // 简单AI：很少叫分
        if (r < 15 && hasHighCards >= 2) {
          score = 3;
        } else if (r < 40) {
          score = 1;
        } else {
          score = 0;
        }
        break;

      case AiDifficulty.normal:
        // 普通AI：适中的叫分策略
        if (hasHighCards >= 3) {
          if (r < 40) score = 3;
          else if (r < 70) score = 2;
          else score = 1;
        } else if (hasGoodCards >= 2) {
          if (r < 30) score = 2;
          else if (r < 60) score = 1;
          else score = 0;
        } else {
          if (r < 20) score = 1;
          else score = 0;
        }
        break;

      case AiDifficulty.hard:
        // 困难AI：更积极的叫分
        if (hasHighCards >= 2) {
          if (r < 60) score = 3;
          else if (r < 85) score = 2;
          else score = 1;
        } else if (hasGoodCards >= 3) {
          if (r < 50) score = 2;
          else if (r < 80) score = 1;
          else score = 0;
        } else {
          if (r < 35) score = 1;
          else score = 0;
        }
        break;
    }

    bid(score);
  }

  void _makeAiPlay(int aiId, AiDifficulty difficulty) {
    final aiHand = state.players[aiId].hand;
    final isFreePlay = (state.lastPlayerId == null || state.lastPlayerId == aiId);

    if (isFreePlay) {
      // 自由出牌策略
      _playFreeHand(aiHand, difficulty);
    } else {
      // 管牌策略
      _playBeatingHand(aiId, difficulty);
    }
  }

  void _playFreeHand(List<PokerCard> hand, AiDifficulty difficulty) {
    if (hand.isEmpty) return;

    // 按牌型分组
    final groups = _groupCards(hand);

    switch (difficulty) {
      case AiDifficulty.easy:
        // 简单AI：随机出牌或出最小的
        if (Random().nextInt(100) < 30 && groups.isNotEmpty) {
          final randomGroup = groups.values.elementAt(Random().nextInt(groups.length));
          playCards(randomGroup.toList());
        } else {
          playCards([hand.last]); // 出最小的单张
        }
        break;

      case AiDifficulty.normal:
        // 普通AI：优先出小牌组合
        if (groups.containsKey(2) && groups[2]!.length >= 3) {
          // 出三张
          playCards(groups[2]!.take(3).toList());
        } else if (groups.containsKey(2) && groups[2]!.length >= 2) {
          // 出对子
          playCards(groups[2]!.take(2).toList());
        } else {
          // 出单张
          playCards([hand.last]);
        }
        break;

      case AiDifficulty.hard:
        // 困难AI：更智能的出牌
        // 优先出能带走更多牌的组合
        if (groups.containsKey(3) && groups[3]!.length >= 2) {
          // 飞机或炸弹
          playCards(groups[3]!.take(3).toList());
        } else if (groups.containsKey(2) && groups[2]!.length >= 3) {
          // 三连对
          final pairs = groups[2]!.take(6).toList();
          playCards(pairs);
        } else if (groups.containsKey(2) && groups[2]!.length >= 2) {
          // 出对子
          playCards(groups[2]!.take(2).toList());
        } else {
          // 出单张
          playCards([hand.last]);
        }
        break;
    }
  }

  void _playBeatingHand(int aiId, AiDifficulty difficulty) {
    final targetType = state.lastHandType!;
    final aiHand = state.players[aiId].hand;

    // 尝试找到能管住上一手的牌
    final beatingCards = _findBeatingCards(aiHand, targetType);

    if (beatingCards.isEmpty) {
      pass();
      return;
    }

    // 根据难度决定是否要管
    final r = Random().nextInt(100);
    bool shouldPlay = true;

    switch (difficulty) {
      case AiDifficulty.easy:
        shouldPlay = r < 60; // 60%概率管牌
        break;
      case AiDifficulty.normal:
        shouldPlay = r < 80; // 80%概率管牌
        break;
      case AiDifficulty.hard:
        shouldPlay = r < 95; // 95%概率管牌
        break;
    }

    if (shouldPlay) {
      // 选择最小的能管住的牌
      final minBeating = beatingCards.reduce((a, b) => a.rank < b.rank ? a : b);
      playCards([minBeating]);
    } else {
      pass();
    }
  }

  Map<int, List<PokerCard>> _groupCards(List<PokerCard> hand) {
    final groups = <int, List<PokerCard>>{};
    for (final card in hand) {
      groups.putIfAbsent(card.rank, () => []).add(card);
    }
    // 按rank排序
    for (final key in groups.keys) {
      groups[key]!.sort();
    }
    return groups;
  }

  List<PokerCard> _findBeatingCards(List<PokerCard> hand, HandType targetType) {
    final beatingCards = <PokerCard>[];

    // 检查炸弹和王炸
    final groups = _groupCards(hand);
    for (final cards in groups.values) {
      if (cards.length >= 4) {
        // 炸弹可以打任意牌型
        beatingCards.addAll(cards);
      }
    }

    // 检查能否用普通牌型管住
    for (final card in hand) {
      if (_canBeat(card, targetType)) {
        beatingCards.add(card);
      }
    }

    return beatingCards;
  }

  bool _canBeat(PokerCard card, HandType targetType) {
    if (targetType.type == CardType.single) {
      return card.rank > targetType.value;
    } else if (targetType.type == CardType.pair) {
      // 需要找到相同rank的牌
      return false; // 简化实现
    }
    return false;
  }
}

final gameProvider = StateNotifierProvider<GameController, GameState>((ref) {
  return GameController();
});
