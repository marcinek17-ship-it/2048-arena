import 'dart:math';

class RewardDrawPrize {
  final String id;
  final String label;
  final int weight;
  final int coins;
  final int bombs;
  final int undos;

  const RewardDrawPrize({
    required this.id,
    required this.label,
    required this.weight,
    this.coins = 0,
    this.bombs = 0,
    this.undos = 0,
  });
}

class RewardDrawService {
  static const List<RewardDrawPrize> prizes = [
    RewardDrawPrize(id: 'coins_20', label: '20 monet', weight: 30, coins: 20),
    RewardDrawPrize(id: 'coins_30', label: '30 monet', weight: 25, coins: 30),
    RewardDrawPrize(id: 'coins_40', label: '40 monet', weight: 15, coins: 40),
    RewardDrawPrize(id: 'coins_50', label: '50 monet', weight: 10, coins: 50),
    RewardDrawPrize(id: 'bomb_1', label: '1 bomba', weight: 8, bombs: 1),
    RewardDrawPrize(id: 'undo_1', label: '1 cofnięcie', weight: 8, undos: 1),
    RewardDrawPrize(
      id: 'bomb_and_undo',
      label: 'Bomba + cofnięcie',
      weight: 4,
      bombs: 1,
      undos: 1,
    ),
  ];

  static final List<RewardDrawPrize> wheelPrizes = List.unmodifiable([
    prizes[0], // 20 monet
    prizes[4], // bomba
    prizes[1], // 30 monet
    prizes[5], // cofnięcie
    prizes[2], // 40 monet
    prizes[6], // bomba + cofnięcie
    prizes[3], // 50 monet
  ]);

  static int get totalWeight =>
      prizes.fold(0, (total, prize) => total + prize.weight);

  final Random _random;

  RewardDrawService({Random? random}) : _random = random ?? Random();

  RewardDrawPrize draw() => prizeForRoll(_random.nextInt(totalWeight));

  static RewardDrawPrize prizeForRoll(int roll) {
    if (roll < 0 || roll >= totalWeight) {
      throw RangeError.range(roll, 0, totalWeight - 1, 'roll');
    }

    var upperBoundary = 0;
    for (final prize in prizes) {
      upperBoundary += prize.weight;
      if (roll < upperBoundary) return prize;
    }
    throw StateError('Reward draw table is empty.');
  }
}
