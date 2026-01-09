import 'package:flutter/foundation.dart';
import '../../../core/services/websocket_service.dart';
import '../models/poker_card.dart';
import '../models/card_type.dart';
import '../providers/game_provider.dart';

/// 游戏同步服务
/// 负责处理前后端的游戏状态同步
class GameSyncService {
  final WebSocketService _wsService;
  final GameController _gameController;

  GameSyncService(this._wsService, this._gameController);

  /// 初始化游戏同步
  void init() {
    // 监听WebSocket消息
    _wsService.messageStream.listen(_handleWebSocketMessage);
  }

  /// 处理WebSocket消息
  void _handleWebSocketMessage(WebSocketMessage message) {
    if (kDebugMode) {
      print('[GameSync] 收到消息: ${message.type}');
    }

    switch (message.type) {
      case 'ShuffleDone':
        _handleShuffleDone(message.payload);
        break;
      case 'GameStart':
        _handleGameStart(message.payload);
        break;
      case 'LandlordTurn':
        _handleLandlordTurn(message.payload);
        break;
      case 'LandlordResult':
        _handleLandlordResult(message.payload);
        break;
      case 'PlayTurn':
        _handlePlayTurn(message.payload);
        break;
      case 'PlayCardsBroadcast':
        _handlePlayCardsBroadcast(message.payload);
        break;
      case 'GameOver':
        _handleGameOver(message.payload);
        break;
      case 'Error':
        _handleError(message.payload);
        break;
      default:
        if (kDebugMode) {
          print('[GameSync] 未处理的消息类型: ${message.type}');
        }
    }
  }

  /// 处理洗牌完成
  void _handleShuffleDone(Map<String, dynamic>? payload) {
    if (payload == null) return;

    final roomId = payload['room_id'] as String?;
    final shuffled = payload['shuffled'] as bool?;

    if (kDebugMode) {
      print('[GameSync] 洗牌完成: room=$roomId, shuffled=$shuffled');
    }

    if (shuffled == true) {
      // 洗牌成功，等待游戏开始
      // 可以显示洗牌动画
    }
  }

  /// 处理游戏开始
  void _handleGameStart(Map<String, dynamic>? payload) {
    if (payload == null) return;

    final roomId = payload['room_id'] as String?;
    final handCardsJson = payload['hand_cards'] as List?;
    final bottomCardsJson = payload['bottom_cards'] as List?;

    if (kDebugMode) {
      print('[GameSync] 游戏开始: room=$roomId');
    }

    if (handCardsJson != null) {
      // 解析手牌
      final handCards = handCardsJson
          .map((cardStr) => _parseCard(cardStr as String))
          .toList();

      // 更新游戏状态
      _gameController.updateHandCards(handCards);
    }

    if (bottomCardsJson != null) {
      final bottomCards = bottomCardsJson
          .map((cardStr) => _parseCard(cardStr as String))
          .toList();

      _gameController.updateBottomCards(bottomCards);
    }

    // 进入叫地主阶段
    _gameController.setGamePhase(GamePhase.bidding);
  }

  /// 处理轮到叫地主
  void _handleLandlordTurn(Map<String, dynamic>? payload) {
    if (payload == null) return;

    final playerId = payload['player_id'] as String?;

    if (kDebugMode) {
      print('[GameSync] 轮到叫地主: player=$playerId');
    }

    // 如果轮到当前玩家，触发AI决策
    final currentPlayerId = _gameController.currentPlayerId?.toString();
    if (currentPlayerId != null && playerId == currentPlayerId) {
      _makeAiBidDecision();
    }
  }

  /// 处理叫地主结果
  void _handleLandlordResult(Map<String, dynamic>? payload) {
    if (payload == null) return;

    final landlordId = payload['landlord_id'] as String?;
    final bottomCards = payload['bottom_cards'] as List?;

    if (kDebugMode) {
      print('[GameSync] 地主确定: $landlordId');
    }

    // 更新地主身份
    if (landlordId != null) {
      _gameController.setLandlord(landlordId);
    }

    // 地主获得底牌
    if (bottomCards != null && landlordId != null) {
      final cards = bottomCards
          .map((cardStr) => _parseCard(cardStr as String))
          .toList();
      _gameController.addLandlordCards(cards);
    }

    // 进入出牌阶段
    _gameController.setGamePhase(GamePhase.playing);
    _gameController.setCurrentTurn(landlordId);
  }

  /// 处理轮到出牌
  void _handlePlayTurn(Map<String, dynamic>? payload) {
    if (payload == null) return;

    final playerId = payload['player_id'] as String?;

    if (kDebugMode) {
      print('[GameSync] 轮到出牌: player=$playerId');
    }

    _gameController.setCurrentTurn(playerId);

    // 如果轮到当前玩家，触发AI决策
    final currentPlayerId = _gameController.currentPlayerId?.toString();
    if (currentPlayerId != null && playerId == currentPlayerId) {
      _makeAiPlayDecision();
    }
  }

  /// 处理出牌广播
  void _handlePlayCardsBroadcast(Map<String, dynamic>? payload) {
    if (payload == null) return;

    final playerId = payload['player_id'] as String?;
    final cardsJson = payload['cards'] as List?;
    final cardTypeStr = payload['card_type'] as String?;

    if (kDebugMode) {
      print('[GameSync] 出牌广播: player=$playerId, cards=$cardsJson, type=$cardTypeStr');
    }

    if (cardsJson != null) {
      final cards = cardsJson
          .map((cardStr) => _parseCard(cardStr as String))
          .toList();

      // 解析牌型
      final cardType = _parseCardType(cardTypeStr);

      // 更新游戏状态
      _gameController.updateLastPlay(playerId, cards, cardType);
    }
  }

  /// 处理游戏结束
  void _handleGameOver(Map<String, dynamic>? payload) {
    if (payload == null) return;

    final winnerId = payload['winner_id'] as String?;
    final scores = payload['scores'] as List?;
    final bombCount = payload['bomb_count'] as int? ?? 0;
    final rocketCount = payload['rocket_count'] as int? ?? 0;
    final totalMultiplier = payload['total_multiplier'] as int? ?? 1;

    if (kDebugMode) {
      print('[GameSync] 游戏结束: winner=$winnerId, 炸弹=$bombCount, 火箭=$rocketCount, 倍数=$totalMultiplier');
    }

    // 更新游戏状态
    _gameController.setGamePhase(GamePhase.finished);

    // 解析分数
    if (scores != null) {
      final scoreResults = scores.map((score) {
        return ScoreResult(
          playerId: score['player_id'] as String,
          nickname: score['nickname'] as String,
          isWinner: score['is_winner'] as bool,
          scoreChange: score['score_change'] as int,
        );
      }).toList();

      // 传递积分和倍数信息
      _gameController.updateScores(scoreResults, bombCount, rocketCount, totalMultiplier);
    }
  }

  /// 处理错误
  void _handleError(Map<String, dynamic>? payload) {
    if (payload == null) return;

    final code = payload['code'] as int?;
    final message = payload['message'] as String?;

    if (kDebugMode) {
      print('[GameSync] 错误: code=$code, message=$message');
    }

    // 显示错误提示
    // 这里可以触发Snackbar或Dialog显示错误
  }

  /// AI叫地主决策
  void _makeAiBidDecision() {
    final hand = _gameController.currentPlayerHand;
    if (hand == null || hand.isEmpty) return;

    // AI决策逻辑：简单的叫分策略
    final highCardCount = hand.where((card) => card.rank >= 14).length; // A, 2, 王
    int score = 0;

    if (highCardCount >= 3) {
      score = 3; // 好牌叫3分
    } else if (highCardCount >= 2) {
      score = 2; // 中等叫2分
    } else if (highCardCount >= 1) {
      score = 1; // 一般叫1分
    }

    // 发送叫分消息
    sendLandlordCall(score);
  }

  /// AI出牌决策
  void _makeAiPlayDecision() {
    final hand = _gameController.currentPlayerHand;
    if (hand == null || hand.isEmpty) return;

    // 获取上一手牌
    final lastPlay = _gameController.lastPlay;

    List<PokerCard> cardsToPlay;

    if (lastPlay == null) {
      // 自由出牌：出最小的单张
      cardsToPlay = [hand.last];
    } else {
      // 管牌：尝试找到能管住的牌
      final beatingCards = _findBeatingCards(hand, lastPlay.type);
      if (beatingCards.isEmpty) {
        // 管不上，不出
        sendPassTurn();
        return;
      }
      // 出最小的能管住的牌
      cardsToPlay = [beatingCards.first];
    }

    // 发送出牌消息
    sendPlayCards(cardsToPlay);
  }

  /// 查找能管住的牌
  List<PokerCard> _findBeatingCards(List<PokerCard> hand, HandType lastType) {
    final beatingCards = <PokerCard>[];

    for (final card in hand) {
      if (_canBeat(card, lastType)) {
        beatingCards.add(card);
      }
    }

    return beatingCards;
  }

  /// 检查是否能管住指定牌型
  bool _canBeat(PokerCard card, HandType lastType) {
    if (lastType.type == CardType.single) {
      return card.rank > lastType.value;
    }
    // TODO: 实现其他牌型的判断逻辑
    return false;
  }

  /// 发送叫地主消息
  void sendLandlordCall(int score) {
    final message = WebSocketMessage(
      type: 'LandlordCall',
      payload: {
        'score': score,
      },
      ts: DateTime.now().millisecondsSinceEpoch,
    );

    _wsService.send(message);
  }

  /// 发送出牌消息
  void sendPlayCards(List<PokerCard> cards) {
    final message = WebSocketMessage(
      type: 'PlayCards',
      payload: {
        'cards': cards.map((card) => _encodeCard(card)).toList(),
      },
      ts: DateTime.now().millisecondsSinceEpoch,
    );

    _wsService.send(message);
  }

  /// 发送过牌消息
  void sendPassTurn() {
    final message = WebSocketMessage(
      type: 'PassTurn',
      payload: {},
      ts: DateTime.now().millisecondsSinceEpoch,
    );

    _wsService.send(message);
  }

  /// 解析卡牌字符串 (如 "S3" -> PokerCard)
  PokerCard _parseCard(String cardStr) {
    if (cardStr.length < 2) {
      throw FormatException('无效的卡牌格式: $cardStr');
    }

    final suitChar = cardStr[0];
    final rankStr = cardStr.substring(1);

    // 解析花色
    Suit suit;
    switch (suitChar) {
      case 'S':
        suit = Suit.spade;
        break;
      case 'H':
        suit = Suit.heart;
        break;
      case 'D':
        suit = Suit.diamond;
        break;
      case 'C':
        suit = Suit.club;
        break;
      case 'J':
        suit = Suit.none;
        break;
      default:
        throw FormatException('未知花色: $suitChar');
    }

    // 解析点数
    int rank;
    switch (rankStr) {
      case '3':
        rank = 3;
        break;
      case '4':
        rank = 4;
        break;
      case '5':
        rank = 5;
        break;
      case '6':
        rank = 6;
        break;
      case '7':
        rank = 7;
        break;
      case '8':
        rank = 8;
        break;
      case '9':
        rank = 9;
        break;
      case '10':
        rank = 10;
        break;
      case 'J':
        rank = 11;
        break;
      case 'Q':
        rank = 12;
        break;
      case 'K':
        rank = 13;
        break;
      case 'A':
        rank = 14;
        break;
      case '2':
        rank = 15;
        break;
      case 'SJ':
        rank = 16;
        break;
      case 'BJ':
        rank = 17;
        break;
      default:
        throw FormatException('未知点数: $rankStr');
    }

    return PokerCard(suit: suit, rank: rank);
  }

  /// 编码卡牌为字符串
  String _encodeCard(PokerCard card) {
    final suitChar = switch (card.suit) {
      Suit.spade => 'S',
      Suit.heart => 'H',
      Suit.diamond => 'D',
      Suit.club => 'C',
      Suit.none => 'J',
    };

    final rankStr = switch (card.rank) {
      3 => '3',
      4 => '4',
      5 => '5',
      6 => '6',
      7 => '7',
      8 => '8',
      9 => '9',
      10 => '10',
      11 => 'J',
      12 => 'Q',
      13 => 'K',
      14 => 'A',
      15 => '2',
      16 => 'SJ',
      17 => 'BJ',
      _ => throw FormatException('未知点数: ${card.rank}'),
    };

    return suitChar + rankStr;
  }

  /// 解析牌型字符串
  HandType _parseCardType(String? cardTypeStr) {
    if (cardTypeStr == null) {
      return const HandType(type: CardType.single, value: 0, count: 1);
    }

    final cardType = switch (cardTypeStr) {
      'Single' => CardType.single,
      'Pair' => CardType.pair,
      'Triple' => CardType.triple,
      'TripleWithSingle' => CardType.tripleWithOne,
      'TripleWithPair' => CardType.tripleWithPair,
      'Straight' => CardType.straight,
      'ConsecutivePairs' => CardType.straightPair,
      'Airplane' => CardType.plane,
      'Bomb' => CardType.bomb,
      'Rocket' => CardType.rocket,
      'FourWithTwo' => CardType.fourWithTwo,
      'FourWithTwoPairs' => CardType.fourWithTwoPair,
      _ => CardType.single,
    };

    return HandType(type: cardType, value: 0, count: 1);
  }

  /// 清理资源
  void dispose() {
    // 清理监听器等资源
  }
}

/// 分数结果
class ScoreResult {
  final String playerId;
  final String nickname;
  final bool isWinner;
  final int scoreChange;

  ScoreResult({
    required this.playerId,
    required this.nickname,
    required this.isWinner,
    required this.scoreChange,
  });
}
