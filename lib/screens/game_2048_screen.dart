// Plik: lib/screens/game_2048_screen.dart - POPRAWIONY (obsÄąâ€šuga swipe)

import 'dart:async'; // Dla Timer
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Dla KeyboardListener i LogicalKeyboardKey
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Dla odczytu ustawieÄąâ€ž dÄąĹźwiĂ„â„˘ku
import 'package:just_audio/just_audio.dart'; // Biblioteka do odtwarzania dÄąĹźwiĂ„â„˘kÄ‚Ĺ‚w
import 'package:flutter/foundation.dart'; // Dla kDebugMode

import '../config/ad_config.dart';
import '../localization/app_localizations.dart';
import '../services/game_logic_manager.dart';
import '../services/ad_manager.dart';
import '../services/mission_manager.dart';
import '../services/sound_effects.dart';
import '../notifiers/power_up_inventory_notifier.dart';
import '../widgets/app_background.dart';
import '../widgets/click_sound.dart';
import '../widgets/game_feedback_toast.dart';
import '../widgets/player_points_display.dart';
import '../widgets/game_board_widget.dart';
import '../widgets/power_up_icon.dart';
import '../main.dart'; // Dla AppRoutes
import '../screens/settings_screen.dart'; // Dla soundEnabledKey

enum _BombModeSource { inventory, ad }

const _gameNeonCyan = Color(0xFF38D9FF);
const _gameNeonPurple = Color(0xFF2D7DD2);
const _gameGlassPanel = Color(0xCC101827);
const _gameSoftText = Color(0xFFB8C5E0);

class Game2048 extends StatefulWidget {
  final int boardSize;
  final ThreeByThreeDifficulty threeByThreeDifficulty;

  const Game2048({
    required this.boardSize,
    this.threeByThreeDifficulty = ThreeByThreeDifficulty.easy,
    super.key,
  });

  @override
  State<Game2048> createState() => _Game2048State();
}

class _Game2048State extends State<Game2048> with TickerProviderStateMixin {
  static const String _tileMoveSoundAsset = 'assets/sounds/move.mp3';
  static const String _gameOverSoundAsset = 'assets/sounds/lose.mp3';
  static const String _gameWonSoundAsset = 'assets/sounds/win.wav';

  late AdManager _adManagerInstance;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _soundEnabled = true;
  double _soundVolume = 1.0;
  final FocusNode _focusNode = FocusNode();
  _BombModeSource? _activeBombModeSource;
  late final AnimationController _winMessageController;
  bool _showWinMessage = false;
  bool _autoRestartingAfterWin = false;
  bool _screenLoading = true;

  @override
  void initState() {
    super.initState();
    _winMessageController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      value: 0,
    );
    _adManagerInstance = Provider.of<AdManager>(context, listen: false);
    _loadSoundSetting();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_initializeGameScreen());
      }
    });
  }

  Future<void> _initializeGameScreen() async {
    await context.read<GameLogicManager>().initializeOrRestartGame(
          boardSize: widget.boardSize,
          threeByThreeDifficulty: widget.threeByThreeDifficulty,
        );
    if (!mounted) return;

    setState(() {
      _screenLoading = false;
    });
    FocusScope.of(context).requestFocus(_focusNode);
  }

  @override
  void dispose() {
    _winMessageController.dispose();
    _audioPlayer.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _loadSoundSetting() async {
    final prefs = await SharedPreferences.getInstance();
    final soundEnabled = prefs.getBool(soundEnabledKey) ?? true;
    final soundVolume =
        prefs.getDouble(soundVolumeKey) ?? (soundEnabled ? 1.0 : 0.0);
    if (mounted) {
      setState(() {
        _soundEnabled = soundEnabled;
        _soundVolume = soundVolume.clamp(0.0, 1.0);
      });
    }
    await _audioPlayer.setVolume(_soundVolume);
  }

  Future<void> _playTileMoveSound() async {
    if (!_soundEnabled || _soundVolume <= 0) return;
    try {
      await _audioPlayer.setAsset(_tileMoveSoundAsset);
      await _audioPlayer.setVolume(_soundVolume);
      _audioPlayer.play();
    } catch (e) {
      if (kDebugMode) {
        print("BÄąâ€šĂ„â€¦d odtwarzania dÄąĹźwiĂ„â„˘ku ruchu: $e");
      }
    }
  }

  Future<void> _playGameOverSound() async {
    if (!_soundEnabled || _soundVolume <= 0) return;
    try {
      await _audioPlayer.setAsset(_gameOverSoundAsset);
      await _audioPlayer.setVolume(_soundVolume);
      _audioPlayer.play();
    } catch (e) {
      if (kDebugMode) {
        print("BÄąâ€šĂ„â€¦d odtwarzania dÄąĹźwiĂ„â„˘ku koÄąâ€žca gry: $e");
      }
    }
  }

  Future<void> _playGameWonSound() async {
    if (!_soundEnabled || _soundVolume <= 0) return;
    try {
      await _audioPlayer.setAsset(_gameWonSoundAsset);
      await _audioPlayer.setVolume(_soundVolume);
      _audioPlayer.play();
    } catch (e) {
      if (kDebugMode) {
        print("BÄąâ€šĂ„â€¦d odtwarzania dÄąĹźwiĂ„â„˘ku wygranej: $e");
      }
    }
  }

  void _handleSwipeInput(String direction, GameLogicManager gameLogic) {
    if (_autoRestartingAfterWin || _showWinMessage) {
      return;
    }
    if (gameLogic.isBombModeActive) {
      if (kDebugMode) {
        print("Nie moÄąÄ˝na wykonaĂ„â€ˇ ruchu - tryb bomby jest aktywny.");
      }
      return;
    }
    bool moved = gameLogic.handleSwipe(direction);
    if (moved) {
      _playTileMoveSound();
    }
    _showEndGameDialogIfNeeded(gameLogic);
  }

  bool _isEndGameDialogShowing = false;

  void _showEndGameDialogIfNeeded(GameLogicManager gameLogic) {
    if (!gameLogic.gameOver) {
      _isEndGameDialogShowing = false;
      return;
    }
    if (!mounted || _isEndGameDialogShowing || gameLogic.isBombModeActive) {
      return;
    }

    _isEndGameDialogShowing = true;
    if (!gameLogic.gameWon) {
      unawaited(_playGameOverSound());
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && gameLogic.gameOver && gameLogic.gameWon) {
        _displayDialog(gameLogic);
      } else if (mounted) {
        _isEndGameDialogShowing = false;
      }
    });
  }

  void _displayDialog(GameLogicManager gameLogic) {
    void onDialogDismissed() {
      if (mounted) {
        _isEndGameDialogShowing = false;
      }
    }

    if (gameLogic.gameWon && widget.boardSize == 3) {
      _playGameWonSound();
      _showGameWonMessageAndRestart(gameLogic, onDialogDismissed);
    } else {
      _playGameOverSound();
      _showGameOverDialog(gameLogic, onDialogDismissed);
    }
  }

  void _showGameOverDialog(
      GameLogicManager gameLogic, VoidCallback onDialogDismissed) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        final titleText = context.l10n.t('game.gameOver');
        var contentText = context.l10n.yourScore(gameLogic.score);
        if (widget.boardSize != 3) {
          contentText +=
              '\n${context.l10n.bestScoreForBoard(widget.boardSize, gameLogic.getBestScoreForCurrentBoard())}';
        } else {
          contentText +=
              '\n${context.l10n.tryAgainForTarget(gameLogic.currentTargetScore3x3)}';
        }

        return _NeonGameDialog(
          title: titleText,
          content: contentText,
          icon: Icons.sentiment_dissatisfied_rounded,
          actions: <Widget>[
            TextButton(
              onPressed: withClickSound(() async {
                Navigator.of(dialogContext).pop();
                await _startNewGameAfterCompletedRound(gameLogic);
              }),
              style: TextButton.styleFrom(foregroundColor: _gameSoftText),
              child: Text(context.l10n.t('common.newGame')),
            ),
            ElevatedButton(
              onPressed: withClickSound(() {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).popUntil((route) =>
                    route.settings.name == AppRoutes.mainMenu || route.isFirst);
              }),
              style: _neonGameButtonStyle(),
              child: Text(context.l10n.t('common.mainMenu')),
            ),
          ],
        );
      },
    ).then((_) => onDialogDismissed());
  }

  // ignore: unused_element
  void _showGameWonDialog(
      GameLogicManager gameLogic, VoidCallback onDialogDismissed) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return _NeonGameDialog(
          title: context.l10n.t('game.youWon'),
          content: context.l10n.winDialogContent(
            gameLogic.score,
            widget.threeByThreeDifficulty.label,
            gameLogic.currentWins3x3,
          ),
          icon: Icons.emoji_events_rounded,
          actions: <Widget>[
            TextButton(
              onPressed: withClickSound(() async {
                Navigator.of(dialogContext).pop();
                await _startNewGameAfterCompletedRound(gameLogic);
              }),
              style: TextButton.styleFrom(foregroundColor: _gameSoftText),
              child: Text(context.l10n.t('common.nextGame')),
            ),
            ElevatedButton(
              onPressed: withClickSound(() {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).popUntil((route) =>
                    route.settings.name == AppRoutes.mainMenu || route.isFirst);
              }),
              style: _neonGameButtonStyle(),
              child: Text(context.l10n.t('common.mainMenu')),
            ),
          ],
        );
      },
    ).then((_) => onDialogDismissed());
  }

  Future<void> _showGameWonMessageAndRestart(
    GameLogicManager gameLogic,
    VoidCallback onMessageDismissed,
  ) async {
    if (_autoRestartingAfterWin) return;

    _autoRestartingAfterWin = true;
    _winMessageController.value = 1;
    if (mounted) {
      setState(() {
        _showWinMessage = true;
      });
    }

    await Future.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;

    gameLogic.startNewGame(
      boardSize: widget.boardSize,
      threeByThreeDifficulty: widget.threeByThreeDifficulty,
    );
    onMessageDismissed();

    await Future.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;

    await _winMessageController.animateTo(
      0,
      curve: Curves.easeOut,
    );
    if (!mounted) return;

    setState(() {
      _showWinMessage = false;
    });
    _autoRestartingAfterWin = false;
    FocusScope.of(context).requestFocus(_focusNode);
    await _maybeShowBetweenRoundsAd();
  }

  Future<void> _maybeShowBetweenRoundsAd() async {
    await _adManagerInstance.recordCompletedRoundAndMaybeShowInterstitial(
      boardSize: widget.boardSize,
    );
    if (mounted) {
      FocusScope.of(context).requestFocus(_focusNode);
    }
  }

  Future<void> _startNewGameAfterCompletedRound(
    GameLogicManager gameLogic,
  ) async {
    final wasCompletedRound = gameLogic.gameOver;
    gameLogic.startNewGame(
      boardSize: widget.boardSize,
      threeByThreeDifficulty: widget.threeByThreeDifficulty,
    );
    if (wasCompletedRound) {
      await _maybeShowBetweenRoundsAd();
    }
  }

  void _showLimitReachedFeedback(
      String powerUpName, GameLogicManager gameLogic) {
    showGameFeedbackToast(
      context,
      type: GameFeedbackType.warning,
      icon: Icons.lock_clock_outlined,
      message: context.l10n.powerLimitReached(
        powerUpName,
        gameLogic.powerUpLimitForCurrentBoard,
        gameLogic.powerUpLimitForCurrentBoard,
      ),
    );
  }

  Future<bool> _showRewardedAdForPowerUp() async {
    if (!_adManagerInstance.isRewardedAdReady(
      RewardedAdPlacement.powerUp,
    )) {
      _adManagerInstance.loadRewardedAd(RewardedAdPlacement.powerUp);
      showGameFeedbackToast(
        context,
        type: GameFeedbackType.warning,
        icon: Icons.ondemand_video_rounded,
        message: context.l10n.t('ads.notReady'),
      );
      return false;
    }

    final watched = await _adManagerInstance.showRewardedAd(
      context,
      placement: RewardedAdPlacement.powerUp,
      onAdDismissedOrFailed: () {},
    );

    if (!mounted) return false;
    if (watched) {
      context.read<MissionManager>().recordAdWatched();
    }
    return watched;
  }

  bool _validateUndoAvailability(GameLogicManager gameLogic) {
    if (gameLogic.isBombModeActive) {
      showGameFeedbackToast(
        context,
        type: GameFeedbackType.warning,
        icon: Icons.undo_rounded,
        message: context.l10n.t('game.undoBlockedByBomb'),
      );
      return false;
    }
    if (!gameLogic.hasUndoHistory) {
      showGameFeedbackToast(
        context,
        type: GameFeedbackType.warning,
        icon: Icons.history_toggle_off_outlined,
        message: context.l10n.t('game.noUndo'),
      );
      return false;
    }
    if (gameLogic.undoUsesLeft <= 0) {
      _showLimitReachedFeedback(context.l10n.t('game.undos'), gameLogic);
      return false;
    }
    return true;
  }

  Future<void> _usePurchasedUndo(
    GameLogicManager gameLogic,
    PowerUpInventoryNotifier inventory,
  ) async {
    if (inventory.undos <= 0 || !_validateUndoAvailability(gameLogic)) return;
    if (gameLogic.performUndo(fromInventory: true)) {
      unawaited(_playTileMoveSound());
      await inventory.spendUndo();
      if (!mounted) return;
      showGameFeedbackToast(
        context,
        type: GameFeedbackType.success,
        icon: Icons.undo_rounded,
        message: context.l10n.t('game.undoDone'),
      );
    }
  }

  Future<void> _useUndoAfterAd(GameLogicManager gameLogic) async {
    if (!_validateUndoAvailability(gameLogic)) return;
    final watched = await _showRewardedAdForPowerUp();
    if (!mounted || !watched) return;
    if (gameLogic.performUndo()) {
      unawaited(_playTileMoveSound());
      showGameFeedbackToast(
        context,
        type: GameFeedbackType.success,
        icon: Icons.undo_rounded,
        message: context.l10n.t('game.undoAdDone'),
      );
    }
  }

  void _activatePurchasedBomb(
    GameLogicManager gameLogic,
    PowerUpInventoryNotifier inventory,
  ) {
    if (inventory.bombs <= 0) return;
    if (gameLogic.tryActivateBombMode()) {
      _activeBombModeSource = _BombModeSource.inventory;
    }
  }

  Future<void> _activateBombAfterAd(GameLogicManager gameLogic) async {
    final watched = await _showRewardedAdForPowerUp();
    if (!mounted || !watched) return;
    if (gameLogic.tryActivateBombMode()) {
      _activeBombModeSource = _BombModeSource.ad;
      showGameFeedbackToast(
        context,
        type: GameFeedbackType.info,
        icon: Icons.ads_click_outlined,
        message: context.l10n.t('game.chooseTileToRemove'),
      );
    }
  }

  Future<void> _showGraphicalPowerUpChoice({
    required PowerUpIconType type,
    required int inventoryCount,
    required int roundUsesLeft,
    required int roundLimit,
    required String inventoryTooltip,
    required String adTooltip,
    required VoidCallback onUseInventory,
    required VoidCallback onWatchAd,
  }) async {
    final adsAvailable = AdsConfig.adsEnabled;
    final useNeonChoiceDialog =
        widget.boardSize == 3 || widget.boardSize == 4 || widget.boardSize == 5;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final title = context.l10n.t('game.chooseMethod');
        final content = _buildPowerUpChoiceContent(
          dialogContext: dialogContext,
          type: type,
          inventoryCount: inventoryCount,
          roundUsesLeft: roundUsesLeft,
          roundLimit: roundLimit,
          inventoryTooltip: inventoryTooltip,
          adTooltip: adTooltip,
          adsAvailable: adsAvailable,
          onUseInventory: onUseInventory,
          onWatchAd: onWatchAd,
          neonStyle: useNeonChoiceDialog,
        );

        if (useNeonChoiceDialog) {
          return _NeonGameDialog(
            title: title,
            icon: type == PowerUpIconType.bomb
                ? Icons.close_rounded
                : Icons.undo_rounded,
            contentWidget: content,
          );
        }

        return AlertDialog(
          title: Text(
            title,
            textAlign: TextAlign.center,
          ),
          contentPadding: const EdgeInsets.all(20),
          content: content,
        );
      },
    );
  }

  Widget _buildPowerUpChoiceContent({
    required BuildContext dialogContext,
    required PowerUpIconType type,
    required int inventoryCount,
    required int roundUsesLeft,
    required int roundLimit,
    required String inventoryTooltip,
    required String adTooltip,
    required bool adsAvailable,
    required VoidCallback onUseInventory,
    required VoidCallback onWatchAd,
    required bool neonStyle,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.l10n.t('game.inventory').toUpperCase(),
              style: TextStyle(
                color: neonStyle
                    ? (inventoryCount > 0 ? _gameNeonCyan : _gameSoftText)
                    : (inventoryCount > 0
                        ? PowerUpIcon.defaultColor
                        : Colors.grey.shade500),
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            _buildPowerUpButton(
              type: type,
              inventoryCount: inventoryCount,
              roundUsesLeft: roundUsesLeft,
              roundLimit: roundLimit,
              enabled: inventoryCount > 0,
              tooltip: inventoryTooltip,
              neonStyle: neonStyle,
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onUseInventory();
              },
            ),
          ],
        ),
        if (adsAvailable) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              context.l10n.t('game.or').toUpperCase(),
              style: TextStyle(
                color: neonStyle ? _gameSoftText : null,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n.t('game.ad').toUpperCase(),
                style: TextStyle(
                  color: neonStyle ? _gameNeonCyan : null,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              _buildAdChoiceButton(
                highlighted: inventoryCount <= 0,
                tooltip: adTooltip,
                neonStyle: neonStyle,
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  onWatchAd();
                },
              ),
            ],
          ),
        ],
      ],
    );
  }

  Future<void> _handleUndoPressed(
    GameLogicManager gameLogic,
    PowerUpInventoryNotifier inventory,
  ) async {
    if (!_validateUndoAvailability(gameLogic)) return;

    await _showGraphicalPowerUpChoice(
      type: PowerUpIconType.undo,
      inventoryCount: inventory.undos,
      roundUsesLeft: gameLogic.undoUsesLeft,
      roundLimit: gameLogic.powerUpLimitForCurrentBoard,
      inventoryTooltip: inventory.undos > 0
          ? context.l10n.t('game.usePurchasedUndo')
          : context.l10n.t('game.noPurchasedUndos'),
      adTooltip: context.l10n.t('game.undoForAd'),
      onUseInventory: () => _usePurchasedUndo(gameLogic, inventory),
      onWatchAd: () => _useUndoAfterAd(gameLogic),
    );
  }

  Future<void> _handleBombPressed(
    GameLogicManager gameLogic,
    PowerUpInventoryNotifier inventory,
  ) async {
    if (gameLogic.bombUsesLeft <= 0) {
      _showLimitReachedFeedback(context.l10n.t('game.bombs'), gameLogic);
      return;
    }

    await _showGraphicalPowerUpChoice(
      type: PowerUpIconType.bomb,
      inventoryCount: inventory.bombs,
      roundUsesLeft: gameLogic.bombUsesLeft,
      roundLimit: gameLogic.powerUpLimitForCurrentBoard,
      inventoryTooltip: inventory.bombs > 0
          ? context.l10n.t('game.usePurchasedBomb')
          : context.l10n.t('game.noPurchasedBombs'),
      adTooltip: context.l10n.t('game.bombForAd'),
      onUseInventory: () => _activatePurchasedBomb(gameLogic, inventory),
      onWatchAd: () => _activateBombAfterAd(gameLogic),
    );
  }

  Future<void> _handleBombTileTap(
    GameLogicManager gameLogic,
    PowerUpInventoryNotifier inventory,
    int row,
    int col,
  ) async {
    final source = _activeBombModeSource;
    final used = await gameLogic.useBombOnTile(
      row,
      col,
      fromInventory: source == _BombModeSource.inventory,
    );
    if (!mounted) return;
    if (!used) {
      showGameFeedbackToast(
        context,
        type: GameFeedbackType.warning,
        icon: Icons.close_rounded,
        message: context.l10n.t('game.emptyBombTile'),
      );
      return;
    }

    if (source == _BombModeSource.inventory) {
      await inventory.spendBomb();
    }
    _activeBombModeSource = null;
    if (!mounted) return;
    unawaited(SoundEffects.playBomb());
    showGameFeedbackToast(
      context,
      type: GameFeedbackType.success,
      icon: Icons.close_rounded,
      message: context.l10n.t('game.bombUsed'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameLogicManager>(
      builder: (context, gameLogic, child) {
        final inventory = context.watch<PowerUpInventoryNotifier>();

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showEndGameDialogIfNeeded(gameLogic);
        });

        if (_screenLoading || gameLogic.isLoading) {
          return Scaffold(
            appBar: AppBar(
                title: Text(
                    '${context.l10n.t('game.loading')} ${widget.boardSize}x${widget.boardSize}...')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (gameLogic.getCurrentBoardSize() <= 0 || gameLogic.grid.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: Text(context.l10n.t('game.initErrorTitle'))),
            body: Center(
              child: Text(context.l10n.t('game.initErrorContent')),
            ),
          );
        }

        String topRightBoxTitle;
        String topRightBoxValue;

        if (widget.boardSize == 3) {
          topRightBoxTitle =
              '${context.l10n.t('game.wins').toUpperCase()} ${widget.threeByThreeDifficulty.label}';
          topRightBoxValue = '${gameLogic.currentWins3x3}';
        } else {
          topRightBoxTitle = context.l10n.t('game.best').toUpperCase();
          topRightBoxValue = '${gameLogic.getBestScoreForCurrentBoard()}';
        }

        final rescueMode = gameLogic.gameOver &&
            !gameLogic.gameWon &&
            !gameLogic.isBombModeActive;
        final canRescueWithBomb = rescueMode && gameLogic.bombUsesLeft > 0;
        final canRescueWithUndo = rescueMode &&
            gameLogic.hasUndoHistory &&
            gameLogic.undoUsesLeft > 0;
        final useNeonBoardStyle = widget.boardSize == 3 ||
            widget.boardSize == 4 ||
            widget.boardSize == 5;

        return KeyboardListener(
          focusNode: _focusNode,
          autofocus: true,
          onKeyEvent: (KeyEvent event) {
            if (event is KeyDownEvent &&
                !_autoRestartingAfterWin &&
                !_showWinMessage &&
                !gameLogic.gameOver &&
                !gameLogic.isBombModeActive) {
              if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                _handleSwipeInput('up', gameLogic);
              } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                _handleSwipeInput('down', gameLogic);
              } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
                _handleSwipeInput('left', gameLogic);
              } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
                _handleSwipeInput('right', gameLogic);
              } else if (event.logicalKey == LogicalKeyboardKey.keyU) {
                _handleUndoPressed(gameLogic, inventory);
              } else if (event.logicalKey == LogicalKeyboardKey.keyN) {
                _confirmAndStartNewGame(gameLogic);
              }
            }
          },
          child: Scaffold(
            backgroundColor: useNeonBoardStyle ? const Color(0xFF061426) : null,
            appBar: AppBar(
              title: Text(widget.boardSize == 3
                  ? '${context.l10n.t('main.play')} 3x3 ${widget.threeByThreeDifficulty.label}'
                  : '${context.l10n.t('main.play')} ${widget.boardSize}x${widget.boardSize}'),
              backgroundColor:
                  useNeonBoardStyle ? const Color(0xFF061426) : null,
              foregroundColor: useNeonBoardStyle ? Colors.white : null,
              elevation: useNeonBoardStyle ? 0 : null,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: withClickSound(() => Navigator.of(context).pop()),
              ),
              actions: const [
                Padding(
                  padding: EdgeInsets.only(right: 12.0),
                  child: PlayerPointsDisplay(),
                ),
              ],
            ),
            body: AppBackground(
              neonMode: useNeonBoardStyle,
              showFloatingTiles: useNeonBoardStyle,
              child: Stack(
                children: [
                  SafeArea(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        // 1. Sekcja gÄ‚Ĺ‚rna: Wyniki punktowe
                        AnimatedOpacity(
                          opacity: rescueMode ? 0.45 : 1,
                          duration: const Duration(milliseconds: 220),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16.0, vertical: 10.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: <Widget>[
                                _buildScoreBox(
                                  context,
                                  context.l10n.t('game.score').toUpperCase(),
                                  '${gameLogic.score}',
                                  neonStyle: useNeonBoardStyle,
                                ),
                                _buildScoreBox(
                                  context,
                                  topRightBoxTitle,
                                  topRightBoxValue,
                                  neonStyle: useNeonBoardStyle,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // 2. Sekcja gÄ‚Ĺ‚rna dodatkowa: Nowa Gra bezpiecznie przeniesiona na gÄ‚Ĺ‚rĂ„â„˘ planszy
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20.0, vertical: 5.0),
                          child: SizedBox(
                            width: double.infinity,
                            child: _buildRescueHighlight(
                              highlighted: rescueMode,
                              color: Colors.green.shade600,
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.refresh),
                                label: Text(context.l10n.t('common.newGame')),
                                style: rescueMode
                                    ? ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green.shade600,
                                        foregroundColor: Colors.white,
                                      )
                                    : useNeonBoardStyle
                                        ? _neonGameButtonStyle()
                                        : null,
                                onPressed: withClickSound(
                                  () => _confirmAndStartNewGame(gameLogic),
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 5),

                        // 3. Sekcja Äąâ€şrodkowa: Plansza gry
                        Expanded(
                          child: Center(
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                AnimatedOpacity(
                                  opacity: rescueMode ? 0.42 : 1,
                                  duration: const Duration(milliseconds: 220),
                                  child: AbsorbPointer(
                                    absorbing: rescueMode,
                                    child: GameBoardWidget(
                                      board: gameLogic.grid,
                                      boardSize:
                                          gameLogic.getCurrentBoardSize(),
                                      onSwipe: (directionString) {
                                        _handleSwipeInput(
                                            directionString, gameLogic);
                                      },
                                      isBombMode: gameLogic.isBombModeActive,
                                      neonStyle: useNeonBoardStyle,
                                      onTileTap: gameLogic.isBombModeActive
                                          ? (row, col) {
                                              _handleBombTileTap(gameLogic,
                                                  inventory, row, col);
                                            }
                                          : null,
                                    ),
                                  ),
                                ),
                                if (rescueMode)
                                  IgnorePointer(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 22, vertical: 12),
                                      decoration: BoxDecoration(
                                        color: Colors.black
                                            .withValues(alpha: 0.72),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        context.l10n.t('game.noMoves'),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 5),

                        // 4. Sekcja dolna: Panel taktyczny (Bomba ramiĂ„â„˘ w ramiĂ„â„˘ z przyciskiem Cofnij)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20.0, vertical: 10.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              _buildRescueHighlight(
                                highlighted: canRescueWithBomb,
                                color: Colors.orange.shade600,
                                child: _buildPowerUpButton(
                                  type: PowerUpIconType.bomb,
                                  inventoryCount: inventory.bombs,
                                  roundUsesLeft: gameLogic.bombUsesLeft,
                                  roundLimit:
                                      gameLogic.powerUpLimitForCurrentBoard,
                                  enabled: gameLogic.isBombModeActive ||
                                      !gameLogic.gameOver ||
                                      canRescueWithBomb,
                                  active: gameLogic.isBombModeActive,
                                  tooltip: gameLogic.isBombModeActive
                                      ? context.l10n.t('game.cancelBombMode')
                                      : '${context.l10n.t('game.bombTooltip')}. ${context.l10n.t('game.limit')}: ${gameLogic.bombUsesLeft}/${gameLogic.powerUpLimitForCurrentBoard}',
                                  neonStyle: useNeonBoardStyle,
                                  onPressed: () {
                                    if (gameLogic.isBombModeActive) {
                                      gameLogic.cancelBombMode();
                                      _activeBombModeSource = null;
                                    } else {
                                      _handleBombPressed(gameLogic, inventory);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 22),
                              _buildRescueHighlight(
                                highlighted: canRescueWithUndo,
                                color: Colors.orange.shade700,
                                child: _buildPowerUpButton(
                                  type: PowerUpIconType.undo,
                                  inventoryCount: inventory.undos,
                                  roundUsesLeft: gameLogic.undoUsesLeft,
                                  roundLimit:
                                      gameLogic.powerUpLimitForCurrentBoard,
                                  enabled: !gameLogic.isBombModeActive &&
                                      (!gameLogic.gameOver ||
                                          canRescueWithUndo),
                                  tooltip:
                                      '${context.l10n.t('game.undoTooltip')}. ${context.l10n.t('game.limit')}: ${gameLogic.undoUsesLeft}/${gameLogic.powerUpLimitForCurrentBoard}',
                                  neonStyle: useNeonBoardStyle,
                                  onPressed: () =>
                                      _handleUndoPressed(gameLogic, inventory),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_showWinMessage) _buildWinMessageOverlay(context),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildWinMessageOverlay(BuildContext context) {
    return Positioned.fill(
      child: AbsorbPointer(
        child: FadeTransition(
          opacity: _winMessageController,
          child: Container(
            color: Colors.black.withValues(alpha: 0.18),
            alignment: Alignment.center,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
              decoration: BoxDecoration(
                color: Colors.green.shade600.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Text(
                context.l10n.t('game.youWon'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPowerUpButton({
    required PowerUpIconType type,
    required int inventoryCount,
    required int roundUsesLeft,
    required int roundLimit,
    required bool enabled,
    required String tooltip,
    required VoidCallback onPressed,
    bool active = false,
    bool neonStyle = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkResponse(
            onTap: enabled ? withClickSound(onPressed) : null,
            radius: 38,
            containedInkWell: false,
            child: SizedBox(
              width: 76,
              height: 72,
              child: Opacity(
                opacity: enabled ? 1 : 0.45,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    if (neonStyle)
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.all(7),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.96),
                                  _gameNeonCyan.withValues(alpha: 0.28),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              border: Border.all(
                                color: _gameNeonCyan.withValues(alpha: 0.30),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      _gameNeonPurple.withValues(alpha: 0.18),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    PowerUpInventoryIcon(
                      type: type,
                      count: inventoryCount,
                      roundUsesLeft: roundUsesLeft,
                      roundLimit: roundLimit,
                      size: 54,
                    ),
                    if (active)
                      Positioned(
                        right: 2,
                        top: 0,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: Colors.red.shade700,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  ButtonStyle _neonGameButtonStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: _gameGlassPanel,
      foregroundColor: Colors.white,
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      side: BorderSide(
        color: _gameNeonCyan.withValues(alpha: 0.28),
      ),
      textStyle: const TextStyle(
        fontWeight: FontWeight.w900,
      ),
    );
  }

  Widget _buildAdChoiceButton({
    required bool highlighted,
    required String tooltip,
    required VoidCallback onPressed,
    bool neonStyle = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkResponse(
            onTap: withClickSound(onPressed),
            radius: 38,
            child: SizedBox(
              width: 68,
              height: 72,
              child: Center(
                child: Container(
                  width: neonStyle ? 58 : null,
                  height: neonStyle ? 58 : null,
                  alignment: Alignment.center,
                  decoration: neonStyle
                      ? BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.96),
                              _gameNeonCyan.withValues(alpha: 0.28),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          border: Border.all(
                            color: _gameNeonCyan.withValues(alpha: 0.30),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _gameNeonPurple.withValues(alpha: 0.18),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        )
                      : null,
                  child: Icon(
                    Icons.ondemand_video_rounded,
                    size: neonStyle ? 42 : 54,
                    color: neonStyle
                        ? (highlighted
                            ? _gameNeonCyan
                            : PowerUpIcon.defaultColor)
                        : (highlighted
                            ? Colors.blue.shade700
                            : PowerUpIcon.defaultColor),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRescueHighlight({
    required bool highlighted,
    required Color color,
    required Widget child,
  }) {
    if (!highlighted) return child;

    return TweenAnimationBuilder<double>(
      key: ValueKey(color),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeInOut,
      builder: (context, value, animatedChild) {
        final glow = 5 + (10 * (1 - (2 * value - 1).abs()));
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(38),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.65),
                blurRadius: glow,
                spreadRadius: 1.5,
              ),
            ],
          ),
          child: animatedChild,
        );
      },
      child: child,
    );
  }

  void _confirmAndStartNewGame(GameLogicManager gameLogic) {
    if (gameLogic.isBombModeActive) {
      showGameFeedbackToast(
        context,
        type: GameFeedbackType.warning,
        icon: Icons.close_rounded,
        message: context.l10n.t('game.finishBombModeFirst'),
      );
      return;
    }
    if (!gameLogic.gameOver && gameLogic.score > 0 && !gameLogic.gameWon) {
      showDialog(
        context: context,
        builder: (dialogContext) {
          return _NeonGameDialog(
            title: context.l10n.t('game.newGameQuestion'),
            content: context.l10n.t('game.unfinishedGameConfirm'),
            icon: Icons.refresh_rounded,
            actions: [
              TextButton(
                onPressed:
                    withClickSound(() => Navigator.of(dialogContext).pop()),
                style: TextButton.styleFrom(
                  foregroundColor: _gameSoftText,
                  textStyle: const TextStyle(fontWeight: FontWeight.w900),
                ),
                child: Text(context.l10n.t('common.cancel')),
              ),
              ElevatedButton(
                onPressed: withClickSound(() {
                  Navigator.of(dialogContext).pop();
                  _startNewGameAfterCompletedRound(
                    gameLogic,
                  );
                }),
                style: _neonGameButtonStyle(),
                child: Text(context.l10n.t('common.startNew')),
              ),
            ],
          );
        },
      );
    } else {
      unawaited(_startNewGameAfterCompletedRound(gameLogic));
    }
  }

  Widget _buildScoreBox(
    BuildContext context,
    String title,
    String value, {
    bool neonStyle = false,
  }) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 124),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: neonStyle
            ? _gameGlassPanel
            : theme.primaryColorDark.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(neonStyle ? 16 : 8),
        border: neonStyle
            ? Border.all(color: _gameNeonCyan.withValues(alpha: 0.22))
            : null,
        boxShadow: [
          BoxShadow(
            color: neonStyle
                ? _gameNeonPurple.withValues(alpha: 0.12)
                : Colors.black.withValues(alpha: 0.15),
            spreadRadius: neonStyle ? 0 : 1,
            blurRadius: neonStyle ? 20 : 3,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            title.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: neonStyle ? _gameSoftText : Colors.white70,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              shadows: neonStyle
                  ? [
                      Shadow(
                        color: _gameNeonCyan.withValues(alpha: 0.38),
                        blurRadius: 12,
                      ),
                    ]
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _NeonGameDialog extends StatelessWidget {
  final String title;
  final String? content;
  final Widget? contentWidget;
  final IconData icon;
  final List<Widget> actions;

  const _NeonGameDialog({
    required this.title,
    required this.icon,
    this.content,
    this.contentWidget,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
        decoration: BoxDecoration(
          color: _gameGlassPanel,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _gameNeonCyan.withValues(alpha: 0.24),
          ),
          boxShadow: [
            BoxShadow(
              color: _gameNeonPurple.withValues(alpha: 0.18),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _gameNeonCyan.withValues(alpha: 0.12),
                    border: Border.all(
                      color: _gameNeonCyan.withValues(alpha: 0.30),
                    ),
                  ),
                  child: Icon(icon, color: _gameNeonCyan, size: 23),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (contentWidget != null)
              Center(child: contentWidget!)
            else
              Text(
                content ?? '',
                style: const TextStyle(
                  color: _gameSoftText,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: actions
                    .map(
                      (action) => Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: action,
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
