import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import '../models/poker_card.dart';
import '../models/card_type.dart';
import '../logic/poker_rules.dart';
import 'dart:math';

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
    );
  }
}

class GameController extends StateNotifier<GameState> {
  GameController() : super(GameState.initial());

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
    // 这里可以计算分数等
    debugPrint('Game Over! Winner: $winnerId');
  }

  /// AI 逻辑
  Future<void> _checkAiTurn() async {
    final turn = state.currentTurn;
    if (turn == 0) return; // 轮到我，不处理
    if (state.stage == GameStage.settlement) return;

    debugPrint('AI turn: $turn');
    
    // 模拟思考时间
    await Future.delayed(const Duration(milliseconds: 1500));
    
    // 如果状态变了（比如被重置），停止
    if (state.currentTurn != turn) return;
    
    if (state.stage == GameStage.bidding) {
      // AI 叫分逻辑：降低叫3分的概率，给玩家更多机会
      // 20% 叫3分，40% 不叫，40% 叫1-2分
      final r = Random().nextInt(100);
      if (r < 20) {
        bid(3);
      } else if (r < 60) {
        bid(0);
      } else {
        bid(Random().nextInt(2) + 1);
      }
    } else if (state.stage == GameStage.playing) {
      // AI 出牌逻辑
      final aiHand = state.players[turn].hand;
      
      // 如果是可以自由出牌（自己是上一手出牌者，或者上一手被清空了）
      bool isFreePlay = (state.lastPlayerId == null || state.lastPlayerId == turn);
      
      if (isFreePlay) {
        // 策略：出最小的单张
        if (aiHand.isNotEmpty) {
           // 找最小的
           playCards([aiHand.last]); // 因为是降序，last 是最小的
        }
      } else {
        // 管牌逻辑
        // 策略：如果是单张，找个刚好大的。管不上就过。
        final targetType = state.lastHandType!;
        
        // 简单实现：只管单张
        if (targetType.type == CardType.single) {
          final targetRank = targetType.value;
          // 找所有比它大的单张 (从后往前找小的)
          PokerCard? toPlay;
          for (int i = aiHand.length - 1; i >= 0; i--) {
            if (aiHand[i].rank > targetRank) {
              toPlay = aiHand[i];
              break;
            }
          }
          
          if (toPlay != null) {
            playCards([toPlay]);
          } else {
            pass();
          }
        } else {
          // 其它牌型太复杂，AI 先全部 pass
          // 除非有炸弹？ Mock AI 先 Pass
          pass();
        }
      }
    }
  }
}

final gameProvider = StateNotifierProvider<GameController, GameState>((ref) {
  return GameController();
});
