import 'dart:math';

import 'package:firstgame/services/arena_match.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Arena starts with a 7x7 board and twenty-four initial twos', () {
    final match = ArenaMatch(humanStarts: true, random: Random(7));

    expect(match.board, hasLength(ArenaMatch.boardSize));
    expect(
        match.board.every((row) => row.length == ArenaMatch.boardSize), isTrue);
    expect(match.board.expand((row) => row).where((value) => value == 2),
        hasLength(ArenaMatch.initialTiles));
    expect(match.board.expand((row) => row).where((value) => value != 0),
        hasLength(ArenaMatch.initialTiles));
    expect(match.isHumanTurn, isTrue);
  });

  test('Each turn starts with fresh tiles, including higher tiles later', () {
    for (final (round, value) in [(1, 2), (4, 4), (7, 8)]) {
      final match = ArenaMatch(humanStarts: true, random: _HighRollRandom());
      match.round = round;
      match.board = List.generate(
        ArenaMatch.boardSize,
        (_) => List.filled(ArenaMatch.boardSize, 0),
      );

      match.endTurn();

      final tiles = match.board.expand((row) => row).where((tile) => tile != 0);
      expect(tiles, hasLength(ArenaMatch.turnStartTileTarget));
      expect(tiles.every((tile) => tile == value), isTrue);
      expect(match.activeParticipant, ArenaParticipant.bot);
    }
  });

  test('Arena awards points only to the participant taking the move', () {
    final match = ArenaMatch(humanStarts: true, random: Random(1));
    match.board = List.generate(7, (_) => List.filled(7, 0));
    match.board[0][0] = 2;
    match.board[0][1] = 2;

    final result = match.move('left');

    expect(result.moved, isTrue);
    expect(result.scoreDelta, 4);
    expect(match.playerScore, 4);
    expect(match.botScore, 0);
    expect(match.movesRemaining, 2);
  });

  test('Arena alternates participants and finishes after all rounds', () {
    final match = ArenaMatch(humanStarts: false, random: Random(2));

    expect(match.isHumanTurn, isFalse);
    for (var round = 1; round <= ArenaMatch.roundsPerMatch; round++) {
      match.endTurn();
      expect(match.isHumanTurn, isTrue);
      match.endTurn();
      if (round < ArenaMatch.roundsPerMatch) {
        expect(match.round, round + 1);
        expect(match.isHumanTurn, isFalse);
      }
    }

    expect(match.matchFinished, isTrue);
  });

  test('Forfeit ends the match and prevents further moves', () {
    final match = ArenaMatch(humanStarts: true, random: Random(3));

    match.forfeit(ArenaParticipant.player);

    expect(match.matchFinished, isTrue);
    expect(match.forfeitedBy, ArenaParticipant.player);
    expect(match.movesRemaining, 0);
    expect(match.move('left').moved, isFalse);
  });
}

class _HighRollRandom implements Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.99;

  @override
  int nextInt(int max) => 0;
}
