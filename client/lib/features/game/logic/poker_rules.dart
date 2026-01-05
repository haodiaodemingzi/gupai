import '../models/poker_card.dart';
import '../models/card_type.dart';

class PokerRules {
  /// 分析选中的牌属于什么牌型
  static HandType analyze(List<PokerCard> cards) {
    if (cards.isEmpty) return HandType.invalid;
    
    // 按 Rank 降序排序 (PokerCard.compareTo 是降序)
    cards.sort();
    
    final len = cards.length;
    final maxRank = cards.first.rank;
    
    // 王炸
    if (len == 2 && cards[0].isBigJoker && cards[1].isSmallJoker) {
      return HandType(type: CardType.rocket, value: 100, count: 2);
    }
    
    // 炸弹
    if (len == 4 && cards.every((c) => c.rank == maxRank)) {
      return HandType(type: CardType.bomb, value: maxRank, count: 4);
    }
    
    // 统计每种 Rank 的数量
    final countMap = <int, int>{};
    for (var c in cards) {
      countMap[c.rank] = (countMap[c.rank] ?? 0) + 1;
    }
    final uniqueRanks = countMap.keys.toList(); // keys 应该是降序的
    
    // 单张
    if (len == 1) {
      return HandType(type: CardType.single, value: maxRank, count: 1);
    }
    
    // 对子
    if (len == 2 && uniqueRanks.length == 1) {
      return HandType(type: CardType.pair, value: maxRank, count: 2);
    }
    
    // 三张
    if (len == 3 && uniqueRanks.length == 1) {
      return HandType(type: CardType.triple, value: maxRank, count: 3);
    }
    
    // 三带一
    if (len == 4) {
      if (countMap.values.contains(3)) {
        // 找到三张的那个 Rank
        int mainRank = countMap.entries.firstWhere((e) => e.value == 3).key;
        return HandType(type: CardType.tripleWithOne, value: mainRank, count: 4);
      }
    }
    
    // 三带二
    if (len == 5) {
      if (countMap.values.contains(3) && countMap.values.contains(2)) {
        int mainRank = countMap.entries.firstWhere((e) => e.value == 3).key;
        return HandType(type: CardType.tripleWithPair, value: mainRank, count: 5);
      }
    }
    
    // 顺子 (5张以上，无2和王，连续)
    if (len >= 5 && uniqueRanks.length == len) {
      if (cards.any((c) => c.rank >= 15)) return HandType.invalid; // 不能有2和王
      
      bool isStraight = true;
      for (int i = 0; i < len - 1; i++) {
        if (cards[i].rank != cards[i + 1].rank + 1) {
          isStraight = false;
          break;
        }
      }
      if (isStraight) {
        return HandType(type: CardType.straight, value: maxRank, count: len);
      }
    }
    
    // 连对 (3对以上，无2和王，连续)
    if (len >= 6 && len % 2 == 0 && uniqueRanks.length == len / 2) {
      if (cards.any((c) => c.rank >= 15)) return HandType.invalid;
      
      bool isStraightPair = true;
      for (var count in countMap.values) {
        if (count != 2) {
          isStraightPair = false;
          break;
        }
      }
      // 检查 Rank 是否连续 (uniqueRanks 是降序)
      if (isStraightPair) {
        for (int i = 0; i < uniqueRanks.length - 1; i++) {
          if (uniqueRanks[i] != uniqueRanks[i + 1] + 1) {
            isStraightPair = false;
            break;
          }
        }
      }
      
      if (isStraightPair) {
        return HandType(type: CardType.straightPair, value: maxRank, count: len);
      }
    }
    
    // 飞机 (暂略，需要更复杂判断，先支持前面的)
    // 简单实现飞机不带
    if (len >= 6 && len % 3 == 0) {
      int planeCount = len ~/ 3;
      // 检查是否有 planeCount 个三张，且连续
      var triples = countMap.entries.where((e) => e.value == 3).map((e) => e.key).toList();
      if (triples.length == planeCount) {
        // 检查连续性
        if (triples.any((r) => r >= 15)) return HandType.invalid; // 不能有2
        bool isContinuous = true;
        for (int i = 0; i < triples.length - 1; i++) {
          if (triples[i] != triples[i+1] + 1) {
             isContinuous = false;
             break;
          }
        }
        if (isContinuous) {
           return HandType(type: CardType.plane, value: triples.first, count: len);
        }
      }
    }
    
    // 四带二 (单)
    if (len == 6) {
       if (countMap.values.contains(4)) {
         int mainRank = countMap.entries.firstWhere((e) => e.value == 4).key;
         return HandType(type: CardType.fourWithTwo, value: mainRank, count: 6);
       }
    }
    
    return HandType.invalid;
  }

  /// 比较 hand 是否能管住 target
  /// [target] 上家出的牌
  /// [play] 当前出的牌
  static bool canBeat(HandType target, HandType play) {
    if (play.type == CardType.invalid) return false;
    
    // 王炸最大
    if (play.type == CardType.rocket) return true;
    if (target.type == CardType.rocket) return false;
    
    // 炸弹
    if (play.type == CardType.bomb) {
      if (target.type != CardType.bomb) return true;
      return play.value > target.value;
    }
    
    // 同类型比较
    if (play.type == target.type && play.count == target.count) {
      return play.value > target.value;
    }
    
    return false;
  }
}
