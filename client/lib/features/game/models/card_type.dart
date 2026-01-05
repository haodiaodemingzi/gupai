enum CardType {
  single,       // 单张
  pair,         // 对子
  triple,       // 三张 (不带)
  tripleWithOne,// 三带一
  tripleWithPair,// 三带二
  straight,     // 顺子 (5+)
  straightPair, // 连对 (3+)
  plane,        // 飞机 (不带)
  planeWithOne, // 飞机带翅膀(单)
  planeWithPair,// 飞机带翅膀(对)
  fourWithTwo,  // 四带二
  fourWithTwoPair, // 四带两对
  bomb,         // 炸弹
  rocket,       // 王炸
  invalid,      // 非法
}

class HandType {
  final CardType type;
  final int value; // 用于比较大小的关键值 (如三带一的三张的值，顺子的最大值)
  final int count; // 牌数

  const HandType({required this.type, required this.value, required this.count});
  
  static const invalid = HandType(type: CardType.invalid, value: 0, count: 0);
  
  @override
  String toString() => 'HandType($type, value: $value, count: $count)';
}
