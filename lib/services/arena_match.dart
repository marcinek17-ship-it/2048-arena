import 'dart:math';

enum ArenaParticipant { player, bot }

class ArenaMoveResult {
  final bool moved;
  final int scoreDelta;

  const ArenaMoveResult({required this.moved, required this.scoreDelta});
}

/// Local, offline-only match logic for the Arena prototype.
/// It deliberately does not use missions, coins, saved scores or power-ups.
class ArenaMatch {
  static const int boardSize = 7;
  static const int initialTiles = 24;
  static const int turnStartTileTarget = initialTiles;
  static const int roundsPerMatch = 10;
  static const int movesPerTurn = 3;

  final Random _random;
  late List<List<int>> board;
  late ArenaParticipant startingParticipant;
  late ArenaParticipant activeParticipant;

  int playerScore = 0;
  int botScore = 0;
  int round = 1;
  int movesRemaining = movesPerTurn;
  bool matchFinished = false;
  ArenaParticipant? forfeitedBy;

  ArenaMatch({required bool humanStarts, Random? random})
      : _random = random ?? Random() {
    startingParticipant =
        humanStarts ? ArenaParticipant.player : ArenaParticipant.bot;
    activeParticipant = startingParticipant;
    board = List.generate(boardSize, (_) => List.filled(boardSize, 0));
    _addInitialTiles();
  }

  bool get isHumanTurn => activeParticipant == ArenaParticipant.player;

  int get activeScore => isHumanTurn ? playerScore : botScore;

  ArenaMoveResult move(String direction) {
    if (matchFinished || movesRemaining <= 0) {
      return const ArenaMoveResult(moved: false, scoreDelta: 0);
    }

    final result = _applyMove(board, direction);
    if (!result.moved) return result;

    if (isHumanTurn) {
      playerScore += result.scoreDelta;
    } else {
      botScore += result.scoreDelta;
    }
    _addRandomTile();
    movesRemaining--;
    return result;
  }

  /// Ends the current participant's turn. A round is completed after both
  /// participants have had one turn.
  void endTurn() {
    if (matchFinished) return;

    if (activeParticipant == startingParticipant) {
      activeParticipant = _otherParticipant(activeParticipant);
      movesRemaining = movesPerTurn;
      _refillBoardForTurn();
      return;
    }

    if (round >= roundsPerMatch) {
      matchFinished = true;
      movesRemaining = 0;
      return;
    }

    round++;
    activeParticipant = startingParticipant;
    movesRemaining = movesPerTurn;
    _refillBoardForTurn();
  }

  void forfeit(ArenaParticipant participant) {
    if (matchFinished) return;
    forfeitedBy = participant;
    matchFinished = true;
    movesRemaining = 0;
  }

  String? bestBotMove() {
    const directions = ['up', 'left', 'right', 'down'];
    String? bestDirection;
    var bestValue = -1;

    for (final direction in directions) {
      final preview = board.map((row) => List<int>.from(row)).toList();
      final result = _applyMove(preview, direction);
      if (!result.moved) continue;

      final emptyCells =
          preview.expand((row) => row).where((value) => value == 0).length;
      final highestTile = preview.expand((row) => row).fold<int>(0, max);
      final value = result.scoreDelta * 100 + emptyCells * 5 + highestTile;
      if (value > bestValue || (value == bestValue && _random.nextBool())) {
        bestValue = value;
        bestDirection = direction;
      }
    }
    return bestDirection;
  }

  void _addInitialTiles() {
    for (var index = 0; index < initialTiles; index++) {
      _addRandomTile(alwaysTwo: true);
    }
  }

  void _refillBoardForTurn() {
    final occupied =
        board.expand((row) => row).where((tile) => tile != 0).length;
    for (var count = occupied; count < turnStartTileTarget; count++) {
      _addRandomTile();
    }
  }

  void _addRandomTile({bool alwaysTwo = false}) {
    final emptyCells = <Point<int>>[];
    for (var row = 0; row < boardSize; row++) {
      for (var column = 0; column < boardSize; column++) {
        if (board[row][column] == 0) {
          emptyCells.add(Point(column, row));
        }
      }
    }
    if (emptyCells.isEmpty) return;

    final cell = emptyCells[_random.nextInt(emptyCells.length)];
    board[cell.y][cell.x] = alwaysTwo ? 2 : _newTileValue();
  }

  int _newTileValue() {
    if (round <= 3) return 2;
    final roll = _random.nextDouble();
    if (round <= 6) return roll < 0.75 ? 2 : 4;
    if (roll < 0.55) return 2;
    if (roll < 0.90) return 4;
    return 8;
  }

  static ArenaParticipant _otherParticipant(ArenaParticipant participant) =>
      participant == ArenaParticipant.player
          ? ArenaParticipant.bot
          : ArenaParticipant.player;

  static ArenaMoveResult _applyMove(List<List<int>> grid, String direction) {
    var moved = false;
    var scoreDelta = 0;

    void updateLine(List<int> original, void Function(List<int>) apply) {
      final merged = _mergeLine(original);
      if (!_sameLine(original, merged.values)) {
        moved = true;
        scoreDelta += merged.scoreDelta;
        apply(merged.values);
      }
    }

    switch (direction) {
      case 'left':
        for (var row = 0; row < boardSize; row++) {
          final original = List<int>.from(grid[row]);
          updateLine(original, (line) => grid[row] = line);
        }
        break;
      case 'right':
        for (var row = 0; row < boardSize; row++) {
          final original = grid[row].reversed.toList();
          updateLine(original, (line) => grid[row] = line.reversed.toList());
        }
        break;
      case 'up':
        for (var column = 0; column < boardSize; column++) {
          final original = List.generate(boardSize, (row) => grid[row][column]);
          updateLine(original, (line) {
            for (var row = 0; row < boardSize; row++) {
              grid[row][column] = line[row];
            }
          });
        }
        break;
      case 'down':
        for (var column = 0; column < boardSize; column++) {
          final original = List.generate(
            boardSize,
            (row) => grid[row][column],
          ).reversed.toList();
          updateLine(original, (line) {
            final restored = line.reversed.toList();
            for (var row = 0; row < boardSize; row++) {
              grid[row][column] = restored[row];
            }
          });
        }
        break;
      default:
        return const ArenaMoveResult(moved: false, scoreDelta: 0);
    }

    return ArenaMoveResult(moved: moved, scoreDelta: scoreDelta);
  }

  static _MergedLine _mergeLine(List<int> line) {
    final compact = line.where((value) => value != 0).toList();
    final output = <int>[];
    var scoreDelta = 0;

    for (var index = 0; index < compact.length; index++) {
      if (index + 1 < compact.length && compact[index] == compact[index + 1]) {
        final mergedValue = compact[index] * 2;
        output.add(mergedValue);
        scoreDelta += mergedValue;
        index++;
      } else {
        output.add(compact[index]);
      }
    }
    while (output.length < boardSize) {
      output.add(0);
    }
    return _MergedLine(output, scoreDelta);
  }

  static bool _sameLine(List<int> first, List<int> second) {
    if (first.length != second.length) return false;
    for (var index = 0; index < first.length; index++) {
      if (first[index] != second[index]) return false;
    }
    return true;
  }
}

class _MergedLine {
  final List<int> values;
  final int scoreDelta;

  const _MergedLine(this.values, this.scoreDelta);
}
