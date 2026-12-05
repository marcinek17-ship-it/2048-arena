import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/arena_match.dart';
import '../widgets/click_sound.dart';
import '../widgets/game_board_widget.dart';

const _neonCyan = Color(0xFF38D9FF);
const _neonPurple = Color(0xFF2D7DD2);
const _glassPanel = Color(0xD90B213B);
const _botOrange = Color(0xFFFFB454);
const _arenaMatchBackgroundAsset = 'assets/ui/arena_match_background_v1.png';
const _arenaMatchHudAsset = 'assets/ui/arena_match_hud_v2.png';
const _arenaDigitAssetDirectory = 'assets/ui/arena_digits';
const _arenaBoardFrameAsset = 'assets/ui/arena_board_frame_a_v2.png';

class ArenaMatchScreen extends StatefulWidget {
  const ArenaMatchScreen({super.key});

  @override
  State<ArenaMatchScreen> createState() => _ArenaMatchScreenState();
}

class _ArenaMatchScreenState extends State<ArenaMatchScreen> {
  ArenaMatch? _match;
  Timer? _turnTimer;
  Timer? _botMoveTimer;
  Timer? _turnTransitionTimer;
  final FocusNode _focusNode = FocusNode();
  int _secondsRemaining = 30;
  bool _resultShown = false;
  bool _showingTurnTransition = false;
  bool _exitFlowOpen = false;
  bool _allowLeave = false;

  static const _hideExitDetailsKey = 'arena_hide_exit_details_v1';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _chooseStarter());
  }

  @override
  void dispose() {
    _turnTimer?.cancel();
    _botMoveTimer?.cancel();
    _turnTransitionTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _chooseStarter() async {
    final humanStarts = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF0B213B),
        title: const Text(
          'Arena testowa',
          style: TextStyle(color: _neonCyan, fontWeight: FontWeight.w900),
        ),
        content: const Text(
          'Wybierz, kto zacznie pierwszą rundę. Ta sama osoba zaczyna każdą rundę.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Zaczyna bot'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Zaczynam ja'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (humanStarts == null) {
      _leaveScreen();
      return;
    }

    setState(() {
      _match = ArenaMatch(humanStarts: humanStarts);
      _resultShown = false;
    });
    _startTurn();
    FocusScope.of(context).requestFocus(_focusNode);
  }

  void _startTurn() {
    final match = _match;
    if (match == null || match.matchFinished) return;
    _turnTimer?.cancel();
    _botMoveTimer?.cancel();
    _turnTransitionTimer?.cancel();
    setState(() {
      _secondsRemaining = 30;
      _showingTurnTransition = true;
    });
    _turnTransitionTimer = Timer(const Duration(milliseconds: 1300), () {
      if (!mounted || _match?.matchFinished == true) return;
      setState(() => _showingTurnTransition = false);
      _beginTimedTurn();
    });
  }

  void _beginTimedTurn() {
    final match = _match;
    if (match == null || match.matchFinished) return;
    _turnTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _match?.matchFinished == true) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
        _endTurn();
      } else {
        setState(() => _secondsRemaining--);
      }
    });

    if (!match.isHumanTurn) {
      _scheduleBotMove();
    }
  }

  void _scheduleBotMove() {
    _botMoveTimer?.cancel();
    _botMoveTimer = Timer(const Duration(milliseconds: 850), () {
      if (!mounted) return;
      final match = _match;
      if (match == null || match.matchFinished || match.isHumanTurn) return;

      final direction = match.bestBotMove();
      if (direction != null) {
        setState(() => match.move(direction));
      }
      if (match.movesRemaining <= 0 || direction == null) {
        _endTurn();
      } else {
        _scheduleBotMove();
      }
    });
  }

  void _onHumanSwipe(String direction) {
    final match = _match;
    if (match == null ||
        !match.isHumanTurn ||
        match.matchFinished ||
        _showingTurnTransition) {
      return;
    }
    final result = match.move(direction);
    if (!result.moved) return;
    setState(() {});
    if (match.movesRemaining <= 0) _endTurn();
  }

  void _endTurn() {
    final match = _match;
    if (match == null || match.matchFinished) return;
    _turnTimer?.cancel();
    _botMoveTimer?.cancel();
    setState(match.endTurn);
    if (match.matchFinished) {
      _showResult();
    } else {
      _startTurn();
    }
  }

  void _leaveScreen() {
    _turnTimer?.cancel();
    _botMoveTimer?.cancel();
    _turnTransitionTimer?.cancel();
    if (!mounted || _allowLeave) return;
    setState(() => _allowLeave = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  Future<void> _showExitMenu() async {
    if (_exitFlowOpen || !mounted) return;
    if (_match == null || _match!.matchFinished) {
      _leaveScreen();
      return;
    }
    _exitFlowOpen = true;
    try {
      final wantsToLeave = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: const Color(0xFF0B213B),
          title: const Text('Menu meczu',
              style: TextStyle(color: _neonCyan, fontWeight: FontWeight.w900)),
          content: const Text(
              'Gra i czas tury trwają także przy otwartym menu.',
              style: TextStyle(color: Colors.white70)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Wróć do meczu'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Opuść mecz',
                  style: TextStyle(color: Colors.redAccent)),
            ),
          ],
        ),
      );
      if (!mounted || wantsToLeave != true || _match?.matchFinished == true) {
        return;
      }
      final confirmed = await _confirmForfeit();
      if (!mounted || !confirmed || _match?.matchFinished == true) return;
      _match!.forfeit(ArenaParticipant.player);
      _leaveScreen();
    } finally {
      _exitFlowOpen = false;
      if (mounted && _match?.matchFinished == true && !_allowLeave) {
        _showResult();
      }
    }
  }

  Future<bool> _confirmForfeit() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return false;
    final hideDetails = preferences.getBool(_hideExitDetailsKey) ?? false;
    var skipDetailsNextTime = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          backgroundColor: const Color(0xFF0B213B),
          title: const Text('Poddać mecz?',
              style: TextStyle(
                  color: Colors.redAccent, fontWeight: FontWeight.w900)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Wyjście oznacza przegraną.',
                  style: TextStyle(color: Colors.white, fontSize: 16)),
              if (!hideDetails) ...[
                const SizedBox(height: 10),
                const Text(
                  'Otwarcie menu nie zatrzymuje czasu. Po potwierdzeniu nie wrócisz do tego meczu.',
                  style: TextStyle(color: Colors.white70),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: skipDetailsNextTime,
                  onChanged: (value) =>
                      updateDialog(() => skipDetailsNextTime = value ?? false),
                  title: const Text('Nie pokazuj szczegółów ponownie',
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Wróć do meczu'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Tak, poddaję się',
                  style: TextStyle(color: Colors.redAccent)),
            ),
          ],
        ),
      ),
    );
    if (skipDetailsNextTime) {
      await preferences.setBool(_hideExitDetailsKey, true);
    }
    return confirmed == true;
  }

  Future<void> _showResult() async {
    if (_resultShown || !mounted || _exitFlowOpen) return;
    _resultShown = true;
    final match = _match!;
    final title = match.playerScore == match.botScore
        ? 'Remis'
        : match.playerScore > match.botScore
            ? 'Wygrywasz!'
            : 'Bot wygrywa';
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF0B213B),
        title: Text(
          title,
          style: const TextStyle(color: _neonCyan, fontWeight: FontWeight.w900),
        ),
        content: Text(
          'Twój wynik: ${match.playerScore}\nWynik bota: ${match.botScore}',
          style: const TextStyle(color: Colors.white70, fontSize: 17),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _leaveScreen();
            },
            child: const Text('Wróć'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _chooseStarter();
            },
            child: const Text('Jeszcze raz'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final match = _match;
    return PopScope(
      canPop: _allowLeave,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _showExitMenu();
      },
      child: KeyboardListener(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: (event) {
          if (event is! KeyDownEvent) return;
          if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
            _onHumanSwipe('up');
          } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
            _onHumanSwipe('down');
          } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
            _onHumanSwipe('left');
          } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
            _onHumanSwipe('right');
          }
        },
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
          ),
          child: Scaffold(
            backgroundColor: const Color(0xFF061426),
            body: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(_arenaMatchBackgroundAsset, fit: BoxFit.cover),
                const Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    height: 270,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x78100D2C), Color(0x00100D2C)],
                        ),
                      ),
                    ),
                  ),
                ),
                match == null
                    ? const Center(
                        child: CircularProgressIndicator(color: _neonCyan),
                      )
                    : Stack(
                        children: [
                          SafeArea(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(5, 8, 5, 8),
                              child: Column(
                                children: [
                                  _buildArenaHud(match),
                                  const SizedBox(height: 8),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 14),
                                      child: Align(
                                        alignment: Alignment.topCenter,
                                        child: _buildFramedBoard(match),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_showingTurnTransition)
                            _buildTurnTransition(match),
                        ],
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFramedBoard(ArenaMatch match) {
    final accent = match.isHumanTurn ? _neonCyan : _botOrange;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Keep the 7 × 7 grid square while fitting both narrow and short phones.
        final sideWidth = constraints.maxWidth * 0.035;
        final capHeight = constraints.maxWidth * 0.085;
        final boardSize = math.min(
          constraints.maxWidth - 2 * sideWidth,
          constraints.maxHeight - 2 * capHeight,
        );
        if (boardSize <= 0) return const SizedBox.shrink();
        final frameWidth = boardSize + 2 * sideWidth;
        final frameHeight = boardSize + 2 * capHeight;
        return SizedBox(
          width: frameWidth,
          height: frameHeight,
          child: Stack(
            children: [
              Positioned.fill(
                left: sideWidth,
                top: capHeight,
                right: sideWidth,
                bottom: capHeight,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.32),
                        blurRadius: 19,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                left: sideWidth,
                top: capHeight,
                right: sideWidth,
                bottom: capHeight,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: GameBoardWidget(
                    board: match.board,
                    boardSize: ArenaMatch.boardSize,
                    onSwipe: _onHumanSwipe,
                    neonStyle: true,
                    fillAvailableSpace: true,
                    arenaStyle: true,
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: _ResponsiveArenaFrame(
                    sideWidth: sideWidth,
                    capHeight: capHeight,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTurnTransition(ArenaMatch match) {
    final isHumanTurn = match.isHumanTurn;
    final accent = isHumanTurn ? _neonCyan : _neonPurple;
    return Positioned.fill(
      child: ColoredBox(
        color: const Color(0xCC080B18),
        child: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 36),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            decoration: BoxDecoration(
              color: _glassPanel,
              borderRadius: BorderRadius.circular(24),
              border:
                  Border.all(color: accent.withValues(alpha: 0.62), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.24),
                  blurRadius: 28,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isHumanTurn
                      ? Icons.play_arrow_rounded
                      : Icons.smart_toy_outlined,
                  color: accent,
                  size: 42,
                ),
                const SizedBox(height: 10),
                Text(
                  isHumanTurn ? 'TWOJA KOLEJ' : 'RUCH BOTA',
                  style: TextStyle(
                    color: accent,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isHumanTurn
                      ? '3 ruchy • 30 sekund'
                      : 'Przygotuj się na swoją turę',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 15),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildArenaHud(ArenaMatch match) {
    final isHuman = match.isHumanTurn;
    final accent = isHuman ? _neonCyan : _botOrange;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Coordinates are measured on the 2100 × 749 HUD artwork.
          final scale = constraints.maxWidth / 2100;
          final artHeight = 749 * scale;
          Widget slot(Rect bounds, Widget child) {
            return Positioned.fromRect(
              rect: Rect.fromLTWH(
                bounds.left * scale,
                bounds.top * scale,
                bounds.width * scale,
                bounds.height * scale,
              ),
              child: Center(
                child: FittedBox(fit: BoxFit.scaleDown, child: child),
              ),
            );
          }

          return SizedBox(
            width: constraints.maxWidth,
            height: artHeight + 24,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: artHeight,
                  child: Image.asset(_arenaMatchHudAsset, fit: BoxFit.fill),
                ),
                Positioned.fromRect(
                  rect: Rect.fromCircle(
                    center: Offset(229 * scale, 269 * scale),
                    radius: 148 * scale,
                  ),
                  child: _buildHudProfile(
                    color: _neonCyan,
                    icon: Icons.person_rounded,
                    active: isHuman,
                  ),
                ),
                Positioned.fromRect(
                  rect: Rect.fromCircle(
                    center: Offset(1871 * scale, 269 * scale),
                    radius: 148 * scale,
                  ),
                  child: _buildHudProfile(
                    color: _botOrange,
                    icon: Icons.smart_toy_rounded,
                    active: !isHuman,
                  ),
                ),
                slot(const Rect.fromLTRB(457, 305, 710, 425),
                    _buildHudScore(match.playerScore, 'Twój wynik')),
                slot(const Rect.fromLTRB(1390, 305, 1643, 425),
                    _buildHudScore(match.botScore, 'Wynik bota')),
                slot(
                  const Rect.fromLTRB(495, 502, 820, 586),
                  _buildRoundDisplay(match.round, ArenaMatch.roundsPerMatch),
                ),
                slot(
                  const Rect.fromLTRB(865, 502, 1235, 586),
                  Semantics(
                    label: 'Pozostały czas: $_secondsRemaining s',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.timer_outlined, color: accent, size: 12),
                        const SizedBox(width: 3),
                        _ArenaDigits(
                          value: _secondsRemaining.toString(),
                          height: 18,
                        ),
                      ],
                    ),
                  ),
                ),
                slot(
                  const Rect.fromLTRB(1280, 502, 1605, 586),
                  Semantics(
                    label: 'Pozostałe ruchy: ${match.movesRemaining}',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var index = 0;
                            index < ArenaMatch.movesPerTurn;
                            index++)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Icon(
                              index < match.movesRemaining
                                  ? Icons.circle
                                  : Icons.circle_outlined,
                              size: 11,
                              color: index < match.movesRemaining
                                  ? accent
                                  : Colors.white30,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  bottom: 0,
                  child: IconButton(
                    tooltip: 'Menu meczu',
                    onPressed: withClickSound(_showExitMenu),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 21,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHudProfile({
    required Color color,
    required IconData icon,
    required bool active,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: active ? color : color.withValues(alpha: 0.25),
          width: active ? 2.5 : 1,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.72),
                  blurRadius: 15,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Center(
        child: Icon(icon, color: color, size: 30),
      ),
    );
  }

  Widget _buildHudScore(int score, String label) {
    return Semantics(
      label: '$label: $score',
      child: _ArenaDigits(value: '$score', height: 25),
    );
  }

  Widget _buildRoundDisplay(int round, int totalRounds) {
    return Semantics(
      label: 'Runda $round z $totalRounds',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ArenaDigits(value: '$round', height: 18),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              '/',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          _ArenaDigits(value: '$totalRounds', height: 18),
        ],
      ),
    );
  }
}

class _ArenaDigits extends StatelessWidget {
  final String value;
  final double height;

  const _ArenaDigits({required this.value, required this.height});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final digit in value.split(''))
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 0.5),
            child: ClipRect(
              child: Align(
                widthFactor: digit == '1' ? 0.60 : 0.80,
                child: Image.asset(
                  '$_arenaDigitAssetDirectory/digit_$digit.png',
                  height: height,
                  width: height,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// Reuses the selected frame art with slim sides, leaving more room for tiles.
class _ResponsiveArenaFrame extends StatefulWidget {
  final double sideWidth;
  final double capHeight;

  const _ResponsiveArenaFrame({
    required this.sideWidth,
    required this.capHeight,
  });

  @override
  State<_ResponsiveArenaFrame> createState() => _ResponsiveArenaFrameState();
}

class _ResponsiveArenaFrameState extends State<_ResponsiveArenaFrame> {
  ImageStream? _imageStream;
  late final ImageStreamListener _listener = ImageStreamListener(_onImage);
  ui.Image? _image;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stream = const AssetImage(_arenaBoardFrameAsset)
        .resolve(createLocalImageConfiguration(context));
    if (_imageStream?.key == stream.key) return;
    _imageStream?.removeListener(_listener);
    _imageStream = stream;
    _image = null;
    stream.addListener(_listener);
  }

  void _onImage(ImageInfo info, bool synchronousCall) {
    if (!mounted) return;
    if (synchronousCall) {
      _image = info.image;
    } else {
      setState(() => _image = info.image);
    }
  }

  @override
  void dispose() {
    _imageStream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      key: const Key('arena-board-frame'),
      painter: _ArenaFramePainter(
        image: _image,
        sideWidth: widget.sideWidth,
        capHeight: widget.capHeight,
      ),
    );
  }
}

class _ArenaFramePainter extends CustomPainter {
  final ui.Image? image;
  final double sideWidth;
  final double capHeight;

  const _ArenaFramePainter({
    required this.image,
    required this.sideWidth,
    required this.capHeight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final art = image;
    if (art == null) return;
    const sourceEdge = 110.0;
    if (art.width <= 2 * sourceEdge || art.height <= 2 * sourceEdge) return;
    final sourceWidth = art.width.toDouble();
    final sourceHeight = art.height.toDouble();
    final paint = Paint()..filterQuality = FilterQuality.high;

    void draw(Rect source, Rect destination) {
      canvas.drawImageRect(art, source, destination, paint);
    }

    final middleSourceWidth = sourceWidth - 2 * sourceEdge;
    final middleSourceHeight = sourceHeight - 2 * sourceEdge;
    final middleWidth = size.width - 2 * capHeight;
    final middleHeight = size.height - 2 * capHeight;

    draw(const Rect.fromLTWH(0, 0, sourceEdge, sourceEdge),
        Rect.fromLTWH(0, 0, capHeight, capHeight));
    draw(Rect.fromLTWH(sourceEdge, 0, middleSourceWidth, sourceEdge),
        Rect.fromLTWH(capHeight, 0, middleWidth, capHeight));
    draw(Rect.fromLTWH(sourceWidth - sourceEdge, 0, sourceEdge, sourceEdge),
        Rect.fromLTWH(size.width - capHeight, 0, capHeight, capHeight));
    draw(Rect.fromLTWH(0, sourceEdge, sourceEdge, middleSourceHeight),
        Rect.fromLTWH(0, capHeight, sideWidth, middleHeight));
    draw(
        Rect.fromLTWH(sourceWidth - sourceEdge, sourceEdge, sourceEdge,
            middleSourceHeight),
        Rect.fromLTWH(
            size.width - sideWidth, capHeight, sideWidth, middleHeight));
    draw(Rect.fromLTWH(0, sourceHeight - sourceEdge, sourceEdge, sourceEdge),
        Rect.fromLTWH(0, size.height - capHeight, capHeight, capHeight));
    draw(
        Rect.fromLTWH(sourceEdge, sourceHeight - sourceEdge, middleSourceWidth,
            sourceEdge),
        Rect.fromLTWH(
            capHeight, size.height - capHeight, middleWidth, capHeight));
    draw(
        Rect.fromLTWH(sourceWidth - sourceEdge, sourceHeight - sourceEdge,
            sourceEdge, sourceEdge),
        Rect.fromLTWH(size.width - capHeight, size.height - capHeight,
            capHeight, capHeight));
  }

  @override
  bool shouldRepaint(_ArenaFramePainter oldDelegate) =>
      image != oldDelegate.image ||
      sideWidth != oldDelegate.sideWidth ||
      capHeight != oldDelegate.capHeight;
}
