enum Suit {
  spade,   // ♠
  heart,   // ♥
  club,    // ♣
  diamond, // ♦
  none,    // Joker
}

class PokerCard implements Comparable<PokerCard> {
  final int rank; // 3-15 (3-2), 16 (Small Joker), 17 (Big Joker)
  final Suit suit;
  
  const PokerCard({required this.rank, required this.suit});

  bool get isJoker => suit == Suit.none;
  bool get isSmallJoker => rank == 16;
  bool get isBigJoker => rank == 17;

  // Convert legacy string format (e.g. "3♠") to PokerCard
  static PokerCard fromString(String cardStr) {
    if (cardStr == '小王' || cardStr == 'JOKER_S') {
      return const PokerCard(rank: 16, suit: Suit.none);
    }
    if (cardStr == '大王' || cardStr == 'JOKER_B') {
      return const PokerCard(rank: 17, suit: Suit.none);
    }
    
    // Handle suits
    Suit suit = Suit.none;
    if (cardStr.contains('♠')) {
      suit = Suit.spade;
    } else if (cardStr.contains('♥')) {
      suit = Suit.heart;
    } else if (cardStr.contains('♣')) {
      suit = Suit.club;
    } else if (cardStr.contains('♦')) {
      suit = Suit.diamond;
    }
    
    // Handle ranks
    String rankStr = cardStr.replaceAll(RegExp(r'[♠♥♣♦]'), '');
    int rank = 0;
    switch (rankStr) {
      case 'J': rank = 11; break;
      case 'Q': rank = 12; break;
      case 'K': rank = 13; break;
      case 'A': rank = 14; break;
      case '2': rank = 15; break;
      default: rank = int.tryParse(rankStr) ?? 3;
    }
    
    return PokerCard(rank: rank, suit: suit);
  }

  @override
  String toString() {
    if (isSmallJoker) return '小王';
    if (isBigJoker) return '大王';
    
    String rankStr;
    switch (rank) {
      case 11: rankStr = 'J'; break;
      case 12: rankStr = 'Q'; break;
      case 13: rankStr = 'K'; break;
      case 14: rankStr = 'A'; break;
      case 15: rankStr = '2'; break;
      default: rankStr = rank.toString();
    }
    
    String suitStr;
    switch (suit) {
      case Suit.spade: suitStr = '♠'; break;
      case Suit.heart: suitStr = '♥'; break;
      case Suit.club: suitStr = '♣'; break;
      case Suit.diamond: suitStr = '♦'; break;
      default: suitStr = '';
    }
    
    return '$rankStr$suitStr';
  }

  @override
  int compareTo(PokerCard other) {
    // Sort descending by rank, then by suit
    if (rank != other.rank) {
      return other.rank - rank;
    }
    return other.suit.index - suit.index;
  }
  
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PokerCard &&
          runtimeType == other.runtimeType &&
          rank == other.rank &&
          suit == other.suit;

  @override
  int get hashCode => rank.hashCode ^ suit.hashCode;

  /// 生成一副完整的牌（54张）
  static List<PokerCard> createDeck() {
    final deck = <PokerCard>[];
    
    // 3 to A (14), 2 (15)
    for (int r = 3; r <= 15; r++) {
      for (var s in [Suit.spade, Suit.heart, Suit.club, Suit.diamond]) {
        deck.add(PokerCard(rank: r, suit: s));
      }
    }
    
    // Jokers
    deck.add(const PokerCard(rank: 16, suit: Suit.none)); // Small
    deck.add(const PokerCard(rank: 17, suit: Suit.none)); // Big
    
    return deck;
  }
}
