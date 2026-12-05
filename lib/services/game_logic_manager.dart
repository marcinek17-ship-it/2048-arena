// Plik: lib/services/game_logic_manager.dart - KOMPLETNY I ZAKTUALIZOWANY DLA BOMBY

import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
// import '../models/tile_model.dart'; // Ten import wydaje siĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Â nieuÄ‚â€žĂ„â€¦Ä‚â€žĂ‹ĹĄywany, moÄ‚â€žĂ„â€¦Ä‚â€žĂ‹ĹĄna usunĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‚Â¦Ă„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‹â€ˇ
import 'mission_manager.dart';
import 'ad_manager.dart'; // NOWY IMPORT

const String _gameStateKey = 'game_state_v2';
const String _bestScoreKeyPrefix = 'best_score_';
const String _wins3x3Key = 'wins_3x3_v1';

enum ThreeByThreeDifficulty {
  easy,
  medium,
  hard;

  String get storageKey => switch (this) {
        ThreeByThreeDifficulty.easy => 'easy',
        ThreeByThreeDifficulty.medium => 'medium',
        ThreeByThreeDifficulty.hard => 'hard',
      };

  String get label => switch (this) {
        ThreeByThreeDifficulty.easy => 'Easy',
        ThreeByThreeDifficulty.medium => 'Medium',
        ThreeByThreeDifficulty.hard => 'Hard',
      };

  int get targetScore => switch (this) {
        ThreeByThreeDifficulty.easy => 500,
        ThreeByThreeDifficulty.medium => 750,
        ThreeByThreeDifficulty.hard => 1000,
      };

  static ThreeByThreeDifficulty fromValue(Object? value) {
    if (value is ThreeByThreeDifficulty) return value;
    if (value is String) {
      return ThreeByThreeDifficulty.values.firstWhere(
        (difficulty) => difficulty.storageKey == value,
        orElse: () => ThreeByThreeDifficulty.easy,
      );
    }
    return ThreeByThreeDifficulty.easy;
  }
}

String _gameStateKeyForBoard(
  int boardSize, {
  ThreeByThreeDifficulty difficulty = ThreeByThreeDifficulty.easy,
}) {
  if (boardSize == 3 && difficulty != ThreeByThreeDifficulty.easy) {
    return '${_gameStateKey}_board_${boardSize}_${difficulty.storageKey}';
  }
  return '${_gameStateKey}_board_$boardSize';
}

String _wins3x3KeyForDifficulty(ThreeByThreeDifficulty difficulty) {
  if (difficulty == ThreeByThreeDifficulty.easy) return _wins3x3Key;
  return '${_wins3x3Key}_${difficulty.storageKey}';
}

class GameLogicManager extends ChangeNotifier {
  static const int maxUndoHistory = 10;

  late int _currentBoardSize =
      0; // Inicjalizacja domyÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąĹşlna, aby uniknĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‚Â¦Ă„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‹â€ˇ late error przed pierwszym ustawieniem
  ThreeByThreeDifficulty _current3x3Difficulty = ThreeByThreeDifficulty.easy;
  List<List<int>> grid = [];
  int score = 0;
  Map<int, int> bestScores = {};
  bool gameOver = false;
  bool gameWon = false;

  List<Map<String, dynamic>> _moveHistory = [];

  int _undoActionsThisGame = 0;
  int get undoActionsThisGame => _undoActionsThisGame;

  static const int targetScore3x3 = 10;
  int get currentTargetScore3x3 => _current3x3Difficulty.targetScore;
  ThreeByThreeDifficulty get current3x3Difficulty => _current3x3Difficulty;
  int _currentWins3x3 = 0;
  int get currentWins3x3 => _currentWins3x3;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  final MissionManager _missionManager;
  final AdManager _adManager; // NOWA ZMIENNA

  int _bombActionsThisGame = 0;
  bool _isBombModeActive = false;
  bool _completedRoundMissionCreditedThisGame = false;
  int _stagedScoreAllBoardsRecordedScoreThisGame = 0;
  int _stagedScore3x3RecordedScoreThisGame = 0;
  int _stagedScore4x4RecordedScoreThisGame = 0;
  int _stagedScore5x5RecordedScoreThisGame = 0;

  int get bombActionsThisGame => _bombActionsThisGame;
  bool get isBombModeActive => _isBombModeActive;
  int get powerUpLimitForCurrentBoard =>
      powerUpLimitForBoard(_currentBoardSize);
  int get bombUsesLeft =>
      max(0, powerUpLimitForCurrentBoard - _bombActionsThisGame);
  int get undoUsesLeft =>
      max(0, powerUpLimitForCurrentBoard - _undoActionsThisGame);
  bool get canUseBombThisGame => bombUsesLeft > 0 && !gameWon;
  bool get hasUndoHistory =>
      _moveHistory.isNotEmpty && !gameWon && !_isBombModeActive;

  static int powerUpLimitForBoard(int boardSize) {
    if (boardSize == 3) return 1;
    if (boardSize == 4) return 2;
    return 3;
  }

  GameLogicManager(this._missionManager, this._adManager) {
    // ZMODYFIKOWANY KONSTRUKTOR
    _initializeData();
  }

  Future<void> _initializeData() async {
    await loadAllBestScores();
    await _loadWins3x3();
    // _currentBoardSize bĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Âdzie ustawione w initializeOrRestartGame
    // lub jeÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąĹşli Ä‚â€žĂ„â€¦Ä‚â€žĂ‹ĹĄadna gra nie jest wczytywana/startowana, pozostanie 0.
  }

  Future<void> initializeOrRestartGame({
    required int boardSize,
    ThreeByThreeDifficulty threeByThreeDifficulty = ThreeByThreeDifficulty.easy,
  }) async {
    _isLoading = true;
    notifyListeners();

    _currentBoardSize = boardSize;
    _current3x3Difficulty =
        boardSize == 3 ? threeByThreeDifficulty : ThreeByThreeDifficulty.easy;
    gameWon = false;

    _bombActionsThisGame = 0;
    _isBombModeActive = false;
    _completedRoundMissionCreditedThisGame = false;
    _stagedScoreAllBoardsRecordedScoreThisGame = 0;
    _stagedScore3x3RecordedScoreThisGame = 0;
    _stagedScore4x4RecordedScoreThisGame = 0;
    _stagedScore5x5RecordedScoreThisGame = 0;

    if (_currentBoardSize == 3) {
      await _loadWins3x3();
    } else if (_currentBoardSize > 0) {
      // Unikaj Ä‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąË‡adowania dla rozmiaru 0
      await _loadBestScoreForCurrentSize();
    }

    bool gameLoaded = await loadGame(
      boardSize: _currentBoardSize,
      threeByThreeDifficulty: _current3x3Difficulty,
    );
    if (gameLoaded) {
      if (kDebugMode) {
        print(
            "GameLogicManager: ZaÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąË‡adowano zapisanĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‚Â¦ grĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Â dla planszy $_currentBoardSize x $_currentBoardSize.");
      }
    } else {
      if (kDebugMode) {
        print(
            "GameLogicManager: Brak zapisu dla planszy $_currentBoardSize x $_currentBoardSize. Rozpoczynam nowĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‚Â¦ grĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Â.");
      }
      startNewGame(
        boardSize: _currentBoardSize,
        threeByThreeDifficulty: _current3x3Difficulty,
      );
    }

    // WCZEÄ‚â€žĂ„â€¦Ă„Ä…Ă‹â€ˇNIEJSZE Ä‚â€žĂ„â€¦Ä‚â€šĂ‚ÂADOWANIE REKLAMY NAGRADZANEJ
    // (JeÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąĹşli _adManager nie jest null - chociaÄ‚â€žĂ„â€¦Ä‚â€žĂ‹ĹĄ powinien byĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‹â€ˇ z konstruktora)
    _adManager.loadRewardedAd(RewardedAdPlacement.powerUp);

    _isLoading = false;
    notifyListeners();
  }

  void startNewGame({
    required int boardSize,
    ThreeByThreeDifficulty? threeByThreeDifficulty,
  }) {
    if (boardSize <= 0) {
      if (kDebugMode) {
        print(
            "GameLogicManager: PrÄ‚â€žĂ˘â‚¬ĹˇĂ„Ä…Ă˘â‚¬Ĺˇba rozpoczĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Âcia gry z nieprawidÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąË‡owym rozmiarem planszy: $boardSize. Pomijam.");
      }
      _isLoading =
          false; // Upewnij siĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Â, Ä‚â€žĂ„â€¦Ä‚â€žĂ‹ĹĄe isLoading jest zresetowane
      notifyListeners();
      return;
    }
    _currentBoardSize = boardSize;
    _current3x3Difficulty = boardSize == 3
        ? threeByThreeDifficulty ?? _current3x3Difficulty
        : ThreeByThreeDifficulty.easy;
    grid = List.generate(
        _currentBoardSize, (_) => List.generate(_currentBoardSize, (_) => 0));
    score = 0;
    gameOver = false;
    gameWon = false;
    _moveHistory.clear();
    _undoActionsThisGame = 0;
    _bombActionsThisGame = 0;
    _isBombModeActive = false;
    _completedRoundMissionCreditedThisGame = false;
    _stagedScoreAllBoardsRecordedScoreThisGame = 0;
    _stagedScore3x3RecordedScoreThisGame = 0;
    _stagedScore4x4RecordedScoreThisGame = 0;
    _stagedScore5x5RecordedScoreThisGame = 0;

    addInitialTiles();

    if (_currentBoardSize != 3) {
      _updateBestScoreIfNeeded();
    }

    _adManager.loadRewardedAd(RewardedAdPlacement.powerUp);

    saveGame();
    notifyListeners();
    if (kDebugMode) {
      print(
          "GameLogicManager: RozpoczĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Âto nowĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‚Â¦ grĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Â ${_currentBoardSize}x$_currentBoardSize.");
    }
  }

  void addInitialTiles() {
    if (_currentBoardSize <= 0) return; // Zabezpieczenie
    addRandomTile();
    addRandomTile();
  }

  bool handleSwipe(String direction) {
    if (gameOver || _isBombModeActive || _currentBoardSize <= 0) return false;

    Map<String, dynamic> previousState = {
      'grid': grid.map((row) => List<int>.from(row)).toList(),
      'score': score,
      'gameWon': gameWon
    };

    bool moved = false;
    switch (direction.toLowerCase()) {
      case 'left':
        moved = _moveLeft();
        break;
      case 'right':
        moved = _moveRight();
        break;
      case 'up':
        moved = _moveUp();
        break;
      case 'down':
        moved = _moveDown();
        break;
    }

    if (moved) {
      _saveStateToHistory(previousState);
      addRandomTile();
      _checkGameStatusAfterMove();

      if (!gameOver && _currentBoardSize != 3) {
        _updateBestScoreIfNeeded();
      }
      saveGame();
      notifyListeners();
      return true;
    }
    return false;
  }

  void _saveStateToHistory(Map<String, dynamic> state) {
    if (_moveHistory.length >= maxUndoHistory) {
      _moveHistory.removeAt(0);
    }
    _moveHistory.add(state);
  }

  bool canUndo() {
    return hasUndoHistory && undoUsesLeft > 0;
  }

  bool performUndo({bool fromInventory = false}) {
    if (canUndo()) {
      final lastState = _moveHistory.removeLast();
      grid = List<List<int>>.from((lastState['grid'] as List<dynamic>)
          .map((row) => List<int>.from(row as List<dynamic>)));
      score = lastState['score'] as int;
      gameWon = lastState['gameWon'] as bool? ?? false;

      _undoActionsThisGame++;
      _missionManager.recordUndoUsed(fromInventory: fromInventory);
      gameOver =
          false; // CofniĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Âcie moÄ‚â€žĂ„â€¦Ä‚â€žĂ‹ĹĄe oznaczaĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‹â€ˇ, Ä‚â€žĂ„â€¦Ä‚â€žĂ‹ĹĄe gra nie jest juÄ‚â€žĂ„â€¦Ä‚â€žĂ‹ĹĄ skoÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąÄľczona

      _updateScoreMissionProgressForCurrentRound();

      if (_currentBoardSize != 3) {
        _updateBestScoreIfNeeded();
      }
      saveGame();
      notifyListeners();
      return true;
    }
    return false;
  }

  void performUndoAfterAd() {
    performUndo();
  }

  void addRandomTile() {
    if (gameOver || _currentBoardSize <= 0) return;
    List<Point<int>> availablePositions = [];
    for (int y = 0; y < _currentBoardSize; y++) {
      for (int x = 0; x < _currentBoardSize; x++) {
        if (grid[y][x] == 0) {
          availablePositions.add(Point(x, y));
        }
      }
    }
    if (availablePositions.isNotEmpty) {
      final random = Random();
      Point<int> position =
          availablePositions[random.nextInt(availablePositions.length)];
      grid[position.y][position.x] = random.nextDouble() < 0.9 ? 2 : 4;
    }
  }

  bool _moveLeft() {
    bool moved = false;
    for (int y = 0; y < _currentBoardSize; y++) {
      List<int> currentLine = grid[y];
      List<int> newLine = _compressAndMerge(List.from(currentLine));
      if (!listEquals(currentLine, newLine)) {
        moved = true;
        grid[y] = newLine;
      }
    }
    return moved;
  }

  bool _moveRight() {
    bool moved = false;
    for (int y = 0; y < _currentBoardSize; y++) {
      List<int> currentLine = grid[y].reversed.toList();
      List<int> newLine = _compressAndMerge(List.from(currentLine));
      if (!listEquals(currentLine, newLine)) {
        moved = true;
        grid[y] = newLine.reversed.toList();
      }
    }
    return moved;
  }

  bool _moveUp() {
    bool moved = false;
    for (int x = 0; x < _currentBoardSize; x++) {
      List<int> currentCol =
          List.generate(_currentBoardSize, (y) => grid[y][x]);
      List<int> newCol = _compressAndMerge(List.from(currentCol));
      if (!listEquals(currentCol, newCol)) {
        moved = true;
        for (int y = 0; y < _currentBoardSize; y++) {
          grid[y][x] = newCol[y];
        }
      }
    }
    return moved;
  }

  bool _moveDown() {
    bool moved = false;
    for (int x = 0; x < _currentBoardSize; x++) {
      List<int> currentCol =
          List.generate(_currentBoardSize, (y) => grid[y][x]).reversed.toList();
      List<int> newCol = _compressAndMerge(List.from(currentCol));
      if (!listEquals(currentCol, newCol)) {
        moved = true;
        List<int> finalCol = newCol.reversed.toList();
        for (int y = 0; y < _currentBoardSize; y++) {
          grid[y][x] = finalCol[y];
        }
      }
    }
    return moved;
  }

  List<int> _compressAndMerge(List<int> line) {
    List<int> filteredLine = line.where((val) => val != 0).toList();
    List<int> newLine = [];
    int currentScoreIncrease = 0;

    for (int i = 0; i < filteredLine.length; i++) {
      if (i + 1 < filteredLine.length &&
          filteredLine[i] == filteredLine[i + 1]) {
        int mergedValue = filteredLine[i] * 2;
        newLine.add(mergedValue);
        currentScoreIncrease += mergedValue;
        _missionManager.recordTileMerge();

        if (_currentBoardSize == 4) {
          _missionManager.record4x4TileCreated(mergedValue);
        } else if (_currentBoardSize == 5) {
          _missionManager.record5x5TileCreated(mergedValue);
        }

        i++;
      } else {
        newLine.add(filteredLine[i]);
      }
    }

    while (newLine.length < _currentBoardSize) {
      newLine.add(0);
    }

    if (currentScoreIncrease > 0) {
      score += currentScoreIncrease;
    }
    _updateScoreMissionProgressForCurrentRound();
    return newLine;
  }

  void _updateScoreMissionProgressForCurrentRound() {
    if (score > _stagedScoreAllBoardsRecordedScoreThisGame) {
      final scoreIncrease = score - _stagedScoreAllBoardsRecordedScoreThisGame;
      _stagedScoreAllBoardsRecordedScoreThisGame = score;
      _missionManager.recordAllBoardsScoreProgress(scoreIncrease);
    }

    if (_currentBoardSize == 3) {
      if (score > _stagedScore3x3RecordedScoreThisGame) {
        final scoreIncrease = score - _stagedScore3x3RecordedScoreThisGame;
        _stagedScore3x3RecordedScoreThisGame = score;
        _missionManager.record3x3ScoreProgress(scoreIncrease);
      }
      return;
    }

    if (_currentBoardSize == 4) {
      if (score > _stagedScore4x4RecordedScoreThisGame) {
        final scoreIncrease = score - _stagedScore4x4RecordedScoreThisGame;
        _stagedScore4x4RecordedScoreThisGame = score;
        _missionManager.record4x4ScoreProgress(scoreIncrease);
      }
      return;
    }

    if (_currentBoardSize == 5) {
      if (score > _stagedScore5x5RecordedScoreThisGame) {
        final scoreIncrease = score - _stagedScore5x5RecordedScoreThisGame;
        _stagedScore5x5RecordedScoreThisGame = score;
        _missionManager.record5x5ScoreProgress(scoreIncrease);
      }
    }
  }

  void _recordCompletedRoundIfNeeded() {
    if (_completedRoundMissionCreditedThisGame) return;

    _completedRoundMissionCreditedThisGame = true;
    _missionManager.recordFinishedGame(
      boardSize: _currentBoardSize,
      finalScore: score,
    );
    _missionManager.recordCompletedRound();
  }

  bool _canAnyMove() {
    if (_currentBoardSize <= 0) return false;
    for (int y = 0; y < _currentBoardSize; y++) {
      for (int x = 0; x < _currentBoardSize; x++) {
        if (grid[y][x] == 0) return true;
      }
    }
    for (int y = 0; y < _currentBoardSize; y++) {
      for (int x = 0; x < _currentBoardSize; x++) {
        if (x < _currentBoardSize - 1 && grid[y][x] == grid[y][x + 1]) {
          return true;
        }
        if (y < _currentBoardSize - 1 && grid[y][x] == grid[y + 1][x]) {
          return true;
        }
      }
    }
    return false;
  }

  void _checkGameStatusAfterMove() {
    if (gameOver || _currentBoardSize <= 0) return;

    if (_currentBoardSize == 3) {
      if (score >= currentTargetScore3x3) {
        if (!gameWon) {
          gameWon = true;
          gameOver = true;
          _incrementAndSaveWins3x3();
          _missionManager.record3x3Win(
            isEasyLevel: _current3x3Difficulty == ThreeByThreeDifficulty.easy,
            isMediumLevel:
                _current3x3Difficulty == ThreeByThreeDifficulty.medium,
            isHardLevel: _current3x3Difficulty == ThreeByThreeDifficulty.hard,
          );
          if (_bombActionsThisGame == 0 && _undoActionsThisGame == 0) {
            _missionManager.record3x3NoPowerWin(
              isEasyLevel: _current3x3Difficulty == ThreeByThreeDifficulty.easy,
              isMediumLevel:
                  _current3x3Difficulty == ThreeByThreeDifficulty.medium,
              isHardLevel: _current3x3Difficulty == ThreeByThreeDifficulty.hard,
            );
          }
          _recordCompletedRoundIfNeeded();
          if (kDebugMode) {
            print(
                "GameLogicManager: Gracz wygraÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąË‡ na planszy 3x3! Wynik: $score. Zaktualizowano misjĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Â wygranej.");
          }
        }
      } else if (!_canAnyMove()) {
        gameWon = false;
        gameOver = true;
        _recordCompletedRoundIfNeeded();
        if (kDebugMode) {
          print(
              "GameLogicManager: Koniec gry na planszy 3x3 (przegrana). Wynik: $score");
        }
      }
    } else {
      if (!_canAnyMove()) {
        gameWon = false;
        gameOver = true;
        _recordCompletedRoundIfNeeded();
        if (kDebugMode) {
          print(
              "GameLogicManager: Koniec gry na planszy $_currentBoardSize x $_currentBoardSize. Wynik: $score");
        }
      }
    }
  }

  // === NOWE METODY DLA POWER-UPA "BOMBA" ===

  bool tryActivateBombMode() {
    if (gameWon || _currentBoardSize <= 0) {
      if (kDebugMode) {
        print(
            "GameLogicManager: Nie moÄ‚â€žĂ„â€¦Ä‚â€žĂ‹ĹĄna aktywowaĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‹â€ˇ bomby (gra zakoÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąÄľczona lub plansza nieprawidÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąË‡owa).");
      }
      return false;
    }
    if (canUseBombThisGame && !_isBombModeActive) {
      _isBombModeActive = true;
      if (kDebugMode) {
        print(
            "GameLogicManager: Tryb Bomby AKTYWOWANY. PozostaÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąË‡o uÄ‚â€žĂ„â€¦Ä‚â€žĂ‹ĹĄyĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‹â€ˇ w tej grze: $bombUsesLeft");
      }
      notifyListeners();
      return true;
    } else if (!canUseBombThisGame) {
      if (kDebugMode) {
        print(
            "GameLogicManager: Limit bomb w tej grze zostaĂ„Ä…Ă˘â‚¬Ĺˇ wykorzystany.");
      }
      // UI powinno obsÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąË‡uÄ‚â€žĂ„â€¦Ä‚â€žĂ‹ĹĄyĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‹â€ˇ wyÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąĹşwietlenie komunikatu na podstawie getter'a bombUsesLeft
    } else if (_isBombModeActive) {
      if (kDebugMode) {
        print(
            "GameLogicManager: Tryb Bomby jest juÄ‚â€žĂ„â€¦Ä‚â€žĂ‹ĹĄ aktywny.");
      }
    }
    return false;
  }

  void cancelBombMode() {
    if (_isBombModeActive) {
      _isBombModeActive = false;
      if (kDebugMode) print("GameLogicManager: Tryb Bomby ANULOWANY.");
      notifyListeners();
    }
  }

  Future<bool> useBombOnTile(
    int row,
    int col, {
    bool fromInventory = false,
  }) async {
    if (!_isBombModeActive || !canUseBombThisGame || _currentBoardSize <= 0) {
      if (kDebugMode) {
        print(
            "GameLogicManager: Nie moĂ„Ä…Ă„Ëťna uĂ„Ä…Ă„ËťyÄ‚â€žĂ˘â‚¬Ë‡ bomby (tryb nieaktywny, limit wykorzystany, gra zakoĂ„Ä…Ă˘â‚¬Ĺľczona lub plansza nieprawidĂ„Ä…Ă˘â‚¬Ĺˇowa).");
      }
      if (_isBombModeActive) cancelBombMode();
      return false;
    }
    if (row < 0 ||
        row >= _currentBoardSize ||
        col < 0 ||
        col >= _currentBoardSize) {
      if (kDebugMode) {
        print(
            "GameLogicManager: Nie moĂ„Ä…Ă„Ëťna uĂ„Ä…Ă„ËťyÄ‚â€žĂ˘â‚¬Ë‡ bomby - wspĂ„â€šÄąâ€šĂ„Ä…Ă˘â‚¬ĹˇrzÄ‚â€žĂ˘â€žËdne poza planszÄ‚â€žĂ˘â‚¬Â¦.");
      }
      cancelBombMode();
      return false;
    }
    if (grid[row][col] == 0) {
      if (kDebugMode) {
        print(
            "GameLogicManager: Nie moĂ„Ä…Ă„Ëťna uĂ„Ä…Ă„ËťyÄ‚â€žĂ˘â‚¬Ë‡ bomby na pustym polu.");
      }
      return false;
    }

    grid[row][col] = 0;
    _bombActionsThisGame++;
    _missionManager.recordBombUsed(fromInventory: fromInventory);
    gameOver = false;
    _isBombModeActive = false;

    if (kDebugMode) {
      print(
          "GameLogicManager: Bomba uĂ„Ä…Ă„Ëťyta na [$row, $col]. PozostaĂ„Ä…Ă˘â‚¬Ĺˇo uĂ„Ä…Ă„ËťyÄ‚â€žĂ˘â‚¬Ë‡ w tej grze: $bombUsesLeft");
    }
    await saveGame();
    notifyListeners();
    return true;
  } // === KONIEC NOWYCH METOD DLA BOMBY ===

  Future<void> saveGame() async {
    if (_currentBoardSize == 0 && _isLoading) {
      if (kDebugMode) {
        print(
            "GameLogicManager: PrÄ‚â€žĂ˘â‚¬ĹˇĂ„Ä…Ă˘â‚¬Ĺˇba zapisu przed peÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąË‡nĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‚Â¦ inicjalizacjĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‚Â¦ (_currentBoardSize to 0). Pomijam.");
      }
      return;
    }
    if (_currentBoardSize <= 0) {
      // OgÄ‚â€žĂ˘â‚¬ĹˇĂ„Ä…Ă˘â‚¬Ĺˇlne zabezpieczenie
      if (kDebugMode) {
        print(
            "GameLogicManager: PrÄ‚â€žĂ˘â‚¬ĹˇĂ„Ä…Ă˘â‚¬Ĺˇba zapisu dla nieprawidÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąË‡owego rozmiaru planszy ($_currentBoardSize). Pomijam.");
      }
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final gameData = json.encode({
      'boardSize': _currentBoardSize,
      'threeByThreeDifficulty': _current3x3Difficulty.storageKey,
      'grid': grid,
      'score': score,
      'gameOver': gameOver,
      'gameWon': gameWon,
      'moveHistory': _moveHistory,
      'undoActionsThisGame': _undoActionsThisGame,
      'bombActionsThisGame': _bombActionsThisGame,
      'completedRoundMissionCreditedThisGame':
          _completedRoundMissionCreditedThisGame,
      'stagedScoreAllBoardsRecordedScoreThisGame':
          _stagedScoreAllBoardsRecordedScoreThisGame,
      'stagedScore3x3RecordedScoreThisGame':
          _stagedScore3x3RecordedScoreThisGame,
      'stagedScore4x4RecordedScoreThisGame':
          _stagedScore4x4RecordedScoreThisGame,
      'stagedScore5x5RecordedScoreThisGame':
          _stagedScore5x5RecordedScoreThisGame,
    });
    await prefs.setString(
      _gameStateKeyForBoard(
        _currentBoardSize,
        difficulty: _current3x3Difficulty,
      ),
      gameData,
    );
    if (kDebugMode) {
      print(
          "GameLogicManager: Gra ${_currentBoardSize}x$_currentBoardSize zapisana. GameOver: $gameOver, GameWon: $gameWon");
    }
  }

  Future<bool> loadGame({
    required int boardSize,
    ThreeByThreeDifficulty threeByThreeDifficulty = ThreeByThreeDifficulty.easy,
  }) async {
    if (boardSize <= 0) {
      if (kDebugMode) {
        print(
            "GameLogicManager: PrÄ‚â€žĂ˘â‚¬ĹˇĂ„Ä…Ă˘â‚¬Ĺˇba wczytania gry dla nieprawidÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąË‡owego rozmiaru planszy: $boardSize. Pomijam.");
      }
      return false;
    }
    final selectedDifficulty =
        boardSize == 3 ? threeByThreeDifficulty : ThreeByThreeDifficulty.easy;
    final prefs = await SharedPreferences.getInstance();
    final boardSpecificKey = _gameStateKeyForBoard(
      boardSize,
      difficulty: selectedDifficulty,
    );
    final boardSpecificGameDataString = prefs.getString(boardSpecificKey);
    final gameDataString =
        boardSpecificGameDataString ?? prefs.getString(_gameStateKey);

    if (gameDataString != null) {
      try {
        final gameData = json.decode(gameDataString);
        if (gameData['boardSize'] != boardSize) {
          if (kDebugMode) {
            print(
                "GameLogicManager: Znaleziono zapis gry dla innego rozmiaru planszy (oczekiwano $boardSize, znaleziono ${gameData['boardSize']}). IgnorujĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Â.");
          }
          // Nie usuwaj zapisu, moÄ‚â€žĂ„â€¦Ä‚â€žĂ‹ĹĄe byĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‹â€ˇ dla innej planszy, ktÄ‚â€žĂ˘â‚¬ĹˇĂ„Ä…Ă˘â‚¬ĹˇrĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‚Â¦ gracz zechce wczytaĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‹â€ˇ pÄ‚â€žĂ˘â‚¬ĹˇĂ„Ä…Ă˘â‚¬ĹˇÄ‚â€žĂ„â€¦Ă„Ä…ÄąĹźniej
          // await prefs.remove(_gameStateKey);
          return false;
        }

        _currentBoardSize = gameData['boardSize'] as int;
        _current3x3Difficulty = _currentBoardSize == 3
            ? ThreeByThreeDifficulty.fromValue(
                gameData['threeByThreeDifficulty'] ?? selectedDifficulty,
              )
            : ThreeByThreeDifficulty.easy;
        grid = (gameData['grid'] as List<dynamic>)
            .map((row) => List<int>.from(row as List<dynamic>))
            .toList();
        score = gameData['score'] as int;
        gameOver = gameData['gameOver'] as bool? ?? false;
        gameWon = gameData['gameWon'] as bool? ?? false;

        if (gameData['moveHistory'] != null) {
          _moveHistory = (gameData['moveHistory'] as List<dynamic>)
              .map((item) =>
                  Map<String, dynamic>.from(item as Map<dynamic, dynamic>))
              .toList();
        } else {
          _moveHistory = [];
        }
        _undoActionsThisGame = gameData['undoActionsThisGame'] as int? ?? 0;
        _bombActionsThisGame = gameData['bombActionsThisGame'] as int? ?? 0;
        _completedRoundMissionCreditedThisGame =
            gameData['completedRoundMissionCreditedThisGame'] as bool? ?? false;
        _stagedScoreAllBoardsRecordedScoreThisGame =
            gameData['stagedScoreAllBoardsRecordedScoreThisGame'] as int? ?? 0;
        _stagedScore3x3RecordedScoreThisGame =
            gameData['stagedScore3x3RecordedScoreThisGame'] as int? ?? 0;
        final legacyStagedScoreWasCredited =
            gameData['stagedScore4x4MissionCreditedThisGame'] as bool? ?? false;
        _stagedScore4x4RecordedScoreThisGame =
            gameData['stagedScore4x4RecordedScoreThisGame'] as int? ??
                (legacyStagedScoreWasCredited ? score : 0);
        _stagedScore5x5RecordedScoreThisGame =
            gameData['stagedScore5x5RecordedScoreThisGame'] as int? ?? 0;

        if (grid.isEmpty ||
            grid.length != _currentBoardSize ||
            (_currentBoardSize > 0 &&
                grid.any((row) => row.length != _currentBoardSize))) {
          if (kDebugMode) {
            print(
                "GameLogicManager: BÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąË‡Ă„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‚Â¦d wczytywania - rozmiar siatki nie pasuje do boardSize lub siatka jest pusta. Rozpoczynam nowĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‚Â¦ grĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Â.");
          }
          await prefs.remove(boardSpecificKey);
          return false;
        }

        _updateScoreMissionProgressForCurrentRound();

        if (boardSpecificGameDataString == null) {
          await saveGame();
        }

        if (gameOver) {
          if (kDebugMode) {
            print(
                "GameLogicManager: Wczytano zakoÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąÄľczonĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‚Â¦ grĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Â. GameOver: $gameOver, GameWon: $gameWon");
          }
        }
        return true;
      } catch (e) {
        if (kDebugMode) {
          print(
              "GameLogicManager: BÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąË‡Ă„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‚Â¦d podczas dekodowania zapisanego stanu gry: $e. Rozpoczynam nowĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‚Â¦ grĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Â.");
        }
        await prefs.remove(boardSpecificKey);
        return false;
      }
    }
    return false;
  }

  Future<void> clearSavedGame() async {
    final prefs = await SharedPreferences.getInstance();
    if (_currentBoardSize > 0) {
      await prefs.remove(
        _gameStateKeyForBoard(
          _currentBoardSize,
          difficulty: _current3x3Difficulty,
        ),
      );
    }
    await prefs.remove(_gameStateKey);
    if (kDebugMode) {
      print(
          "GameLogicManager: UsuniĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Âto zapisany stan gry.");
    }
  }

  Future<void> _loadWins3x3() async {
    final prefs = await SharedPreferences.getInstance();
    _currentWins3x3 =
        prefs.getInt(_wins3x3KeyForDifficulty(_current3x3Difficulty)) ?? 0;
    if (kDebugMode) {
      print(
          "GameLogicManager: ZaÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąË‡adowano liczbĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Â zwyciĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Âstw 3x3: $_currentWins3x3");
    }
  }

  Future<void> _incrementAndSaveWins3x3() async {
    _currentWins3x3++;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _wins3x3KeyForDifficulty(_current3x3Difficulty),
      _currentWins3x3,
    );
    if (kDebugMode) {
      print(
          "GameLogicManager: Zapisano nowĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‚Â¦ liczbĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Â zwyciĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Âstw 3x3: $_currentWins3x3");
    }
    notifyListeners();
  }

  Future<void> resetWins3x3() async {
    _currentWins3x3 = 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_wins3x3KeyForDifficulty(_current3x3Difficulty));
    if (kDebugMode) {
      print(
          "GameLogicManager: Zresetowano liczbĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Â zwyciĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Âstw 3x3.");
    }
    notifyListeners();
  }

  Future<void> _updateBestScoreIfNeeded() async {
    if (_currentBoardSize <= 0 || _currentBoardSize == 3) return;

    final currentBest = bestScores[_currentBoardSize] ?? 0;
    if (score > currentBest) {
      bestScores[_currentBoardSize] = score;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('$_bestScoreKeyPrefix$_currentBoardSize', score);
      if (kDebugMode) {
        print(
            "GameLogicManager: Zaktualizowano najlepszy wynik dla ${_currentBoardSize}x$_currentBoardSize: $score");
      }
      notifyListeners();
    }
  }

  Future<void> _loadBestScoreForCurrentSize() async {
    if (_currentBoardSize <= 0) {
      if (kDebugMode) {
        print(
            "GameLogicManager: _loadBestScoreForCurrentSize pominiĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Âte, _currentBoardSize to 0 lub mniej.");
      }
      return;
    }
    if (_currentBoardSize == 3) {
      bestScores[_currentBoardSize] =
          0; // Dla 3x3 nie ma "best score" w ten sposÄ‚â€žĂ˘â‚¬ĹˇĂ„Ä…Ă˘â‚¬Ĺˇb
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    bestScores[_currentBoardSize] =
        prefs.getInt('$_bestScoreKeyPrefix$_currentBoardSize') ?? 0;
    if (kDebugMode) {
      print(
          "GameLogicManager: ZaÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąË‡adowano najlepszy wynik dla ${_currentBoardSize}x$_currentBoardSize: ${bestScores[_currentBoardSize]}");
    }
  }

  Future<void> loadAllBestScores() async {
    final prefs = await SharedPreferences.getInstance();
    List<int> supportedBoardSizesForBestScore = [
      4,
      5,
      6
    ]; // MoÄ‚â€žĂ„â€¦Ä‚â€žĂ‹ĹĄesz to dynamicznie rozszerzaĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‹â€ˇ

    bestScores
        .clear(); // WyczyÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąĹşĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‹â€ˇ przed zaÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąË‡adowaniem
    for (int size in supportedBoardSizesForBestScore) {
      bestScores[size] = prefs.getInt('$_bestScoreKeyPrefix$size') ?? 0;
    }
    bestScores[3] =
        0; // Dla 3x3 nie ma "best score" w ten sposÄ‚â€žĂ˘â‚¬ĹˇĂ„Ä…Ă˘â‚¬Ĺˇb, ale upewnijmy siĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â‚¬ĹľĂ‹Â, Ä‚â€žĂ„â€¦Ä‚â€žĂ‹ĹĄe jest w mapie

    if (kDebugMode) {
      print(
          "GameLogicManager: ZaÄ‚â€žĂ„â€¦Ä‚ËĂ˘â€šÂ¬ÄąË‡adowano wszystkie najlepsze wyniki (bez 3x3): $bestScores");
    }
  }

  int getBestScoreForCurrentBoard() {
    if (_currentBoardSize <= 0 || !bestScores.containsKey(_currentBoardSize)) {
      return 0;
    }
    if (_currentBoardSize == 3) {
      return 0; // Zgodnie z logikĂ„â€šĂ˘â‚¬ĹľÄ‚ËĂ˘â€šÂ¬Ă‚Â¦, 3x3 nie ma "best score" w tym sensie
    }
    return bestScores[_currentBoardSize] ?? 0;
  }

  int getCurrentBoardSize() {
    return _currentBoardSize;
  }
}
