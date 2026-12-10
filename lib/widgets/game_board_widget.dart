// Plik: lib/widgets/game_board_widget.dart - POPRAWIONY (zmiana obsługi swipe)

import 'package:flutter/material.dart';
import 'dart:math'; // Dla min

// Definicja typu dla callbacku onTileTap
typedef TileTapCallback = void Function(int row, int col);
// Definicja typu dla callbacku onSwipe (teraz przekazuje String)
typedef SwipeCallback = void Function(String direction);

class GameBoardWidget extends StatelessWidget {
  final List<List<int>> board;
  final int boardSize;
  final SwipeCallback onSwipe; // Zaktualizowany typ
  final TileTapCallback? onTileTap;
  final bool isBombMode;
  final bool neonStyle;
  final bool fillAvailableSpace;
  final bool arenaStyle;
  final Set<int> arenaSelected;
  final Set<int>? arenaValid;

  const GameBoardWidget({
    super.key,
    required this.board,
    required this.boardSize,
    required this.onSwipe, // Zaktualizowany typ
    this.onTileTap,
    this.isBombMode = false,
    this.neonStyle = false,
    this.fillAvailableSpace = false,
    this.arenaStyle = false,
    this.arenaSelected = const {},
    this.arenaValid,
  });

  Color _getTileColor(int value) {
    if (arenaStyle) {
      return switch (value) {
        0 => const Color(0xFF211A39),
        2 => const Color(0xFF403267),
        4 => const Color(0xFF59427D),
        8 => const Color(0xFF31537E),
        16 => const Color(0xFF286B89),
        32 => const Color(0xFF258296),
        64 => const Color(0xFF386BA1),
        128 => const Color(0xFF74509B),
        256 => const Color(0xFF94539F),
        512 => const Color(0xFFB9688A),
        1024 => const Color(0xFFC68B57),
        2048 => const Color(0xFFDCB362),
        _ => const Color(0xFFE4C977),
      };
    }
    if (neonStyle) {
      return switch (value) {
        0 => const Color(0xFF111827),
        2 => const Color(0xFF1E2A44),
        4 => const Color(0xFF243B53),
        8 => const Color(0xFF0F766E),
        16 => const Color(0xFF0E7490),
        32 => const Color(0xFF2563EB),
        64 => const Color(0xFF7C3AED),
        128 => const Color(0xFF9333EA),
        256 => const Color(0xFFC026D3),
        512 => const Color(0xFFDB2777),
        1024 => const Color(0xFFF59E0B),
        2048 => const Color(0xFFEAB308),
        4096 => const Color(0xFF22C55E),
        8192 => const Color(0xFF14B8A6),
        _ => const Color(0xFF0F172A),
      };
    }

    switch (value) {
      case 0:
        return const Color(0xFFCDC1B4);
      case 2:
        return const Color(0xFFEEE4DA);
      case 4:
        return const Color(0xFFEDE0C8);
      case 8:
        return const Color(0xFFF2B179);
      case 16:
        return const Color(0xFFF59563);
      case 32:
        return const Color(0xFFF67C5F);
      case 64:
        return const Color(0xFFF65E3B);
      case 128:
        return const Color(0xFFEDCF72);
      case 256:
        return const Color(0xFFEDCC61);
      case 512:
        return const Color(0xFFEDC850);
      case 1024:
        return const Color(0xFFEDC53F);
      case 2048:
        return const Color(0xFFEDC22E);
      case 4096:
        return const Color(0xFF3C3A32);
      case 8192:
        return const Color(0xFF3C3A32);
      default:
        return Colors.black;
    }
  }

  Color _getTileTextColor(int value) {
    if (arenaStyle) {
      return value >= 1024 ? const Color(0xFF30203E) : const Color(0xFFFFF3DC);
    }
    if (neonStyle) {
      return value >= 1024 ? const Color(0xFF0B213B) : Colors.white;
    }
    return value <= 4 ? const Color(0xFF776E65) : Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    if (boardSize <= 0 || board.isEmpty) {
      return const Center(child: Text("Błąd ładowania planszy"));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double availableWidth = constraints.maxWidth;
        final double availableHeight = constraints.maxHeight;
        final double boardDimension = min(availableWidth, availableHeight);
        final double gameAreaSize =
            fillAvailableSpace ? boardDimension : boardDimension * 0.95;
        final double paddingBetweenTiles =
            gameAreaSize * (neonStyle ? 0.04 : 0.03) / boardSize;
        final double tileSize =
            (gameAreaSize - (boardSize + 1) * paddingBetweenTiles) / boardSize;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragEnd: (details) {
            if (isBombMode || (details.primaryVelocity ?? 0) == 0) return;
            // ZMIANA: Przekazywanie stringa
            if (details.primaryVelocity! < -50) onSwipe('up');
            if (details.primaryVelocity! > 50) onSwipe('down');
          },
          onHorizontalDragEnd: (details) {
            if (isBombMode || (details.primaryVelocity ?? 0) == 0) return;
            // ZMIANA: Przekazywanie stringa
            if (details.primaryVelocity! < -50) onSwipe('left');
            if (details.primaryVelocity! > 50) onSwipe('right');
          },
          child: Container(
            width: gameAreaSize,
            height: gameAreaSize,
            padding: EdgeInsets.all(paddingBetweenTiles),
            decoration: BoxDecoration(
              color: arenaStyle
                  ? const Color(0xFF171228)
                  : neonStyle
                      ? const Color(0xD9101827)
                      : const Color(0xFFBBADA0),
              borderRadius: BorderRadius.circular(arenaStyle
                  ? 12
                  : neonStyle
                      ? 18.0
                      : 6.0),
              border: arenaStyle
                  ? Border.all(color: const Color(0xFF785A9F), width: 1.2)
                  : neonStyle
                      ? Border.all(
                          color:
                              const Color(0xFF38D9FF).withValues(alpha: 0.22),
                        )
                      : null,
              boxShadow: arenaStyle
                  ? null
                  : neonStyle
                      ? [
                          BoxShadow(
                            color:
                                const Color(0xFF38D9FF).withValues(alpha: 0.14),
                            blurRadius: 26,
                            offset: const Offset(0, 12),
                          ),
                        ]
                      : null,
            ),
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: boardSize,
                crossAxisSpacing: paddingBetweenTiles,
                mainAxisSpacing: paddingBetweenTiles,
              ),
              itemCount: boardSize * boardSize,
              itemBuilder: (context, index) {
                final row = index ~/ boardSize;
                final col = index % boardSize;
                int tileValue = 0;
                if (row < board.length && col < board[row].length) {
                  tileValue = board[row][col];
                }

                return GestureDetector(
                  onTap: () {
                    if (onTileTap != null && isBombMode) {
                      onTileTap!(row, col);
                    }
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 100),
                    decoration: BoxDecoration(
                      color: _getTileColor(tileValue),
                      gradient: arenaStyle && tileValue != 0
                          ? LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color.lerp(_getTileColor(tileValue),
                                    Colors.white, 0.30)!,
                                _getTileColor(tileValue),
                                Color.lerp(_getTileColor(tileValue),
                                    const Color(0xFF140F28), 0.38)!,
                              ],
                              stops: const [0, 0.48, 1],
                            )
                          : null,
                      borderRadius: BorderRadius.circular(arenaStyle
                          ? 5.0
                          : neonStyle
                              ? 10.0
                              : 3.0),
                      border: arenaSelected.contains(index)
                          ? Border.all(color: Colors.amberAccent,width: 3)
                          : arenaValid != null && arenaValid!.contains(index)
                          ? Border.all(color: Colors.cyanAccent,width: 2)
                          : isBombMode && tileValue != 0 && arenaValid == null
                          ? Border.all(
                              color: neonStyle
                                  ? Colors.redAccent.shade200
                                  : Colors.redAccent.shade700,
                              width: neonStyle ? 2.0 : 2.5,
                            )
                          : arenaStyle
                              ? Border.all(
                                  color: tileValue == 0
                                      ? const Color(0xFF49375E)
                                      : tileValue >= 128
                                          ? const Color(0xFFE8BB77)
                                              .withValues(alpha: 0.9)
                                          : const Color(0xFF8CDCEB)
                                              .withValues(alpha: 0.72),
                                  width: tileValue == 0 ? 1 : 1.25,
                                )
                              : neonStyle
                                  ? Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.06),
                                    )
                                  : null,
                      boxShadow: (neonStyle || arenaStyle) && tileValue != 0
                          ? [
                              BoxShadow(
                                color: _getTileColor(tileValue).withValues(
                                    alpha: arenaStyle ? 0.38 : 0.30),
                                blurRadius: arenaStyle ? 8 : 10,
                                spreadRadius: arenaStyle ? 0.2 : 0.4,
                              ),
                            ]
                          : null,
                    ),
                    child: Center(
                      child: tileValue == 0
                          ? null
                          : Text(
                              tileValue.toString(),
                              style: TextStyle(
                                fontSize: arenaStyle
                                    ? _calculateArenaFontSize(
                                        tileValue, tileSize)
                                    : _calculateFontSize(tileValue, tileSize),
                                fontWeight: FontWeight.w900,
                                letterSpacing: arenaStyle ? -0.5 : null,
                                color: _getTileTextColor(tileValue),
                                shadows: arenaStyle
                                    ? [
                                        Shadow(
                                          color: tileValue >= 1024
                                              ? const Color(0xFFFFE6A6)
                                              : const Color(0xFF150E2D),
                                          offset: const Offset(0.7, 1),
                                          blurRadius: 0,
                                        ),
                                        Shadow(
                                          color: tileValue >= 1024
                                              ? const Color(0xFFFFDC86)
                                                  .withValues(alpha: 0.55)
                                              : const Color(0xFF130A28)
                                                  .withValues(alpha: 0.85),
                                          blurRadius: 4,
                                        ),
                                      ]
                                    : neonStyle && tileValue < 1024
                                        ? [
                                            Shadow(
                                              color: Colors.black
                                                  .withValues(alpha: 0.34),
                                              blurRadius: 8,
                                            ),
                                          ]
                                        : null,
                              ),
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  double _calculateFontSize(int value, double tileSize) {
    if (value >= 10000) return tileSize * 0.2;
    if (value >= 1000) return tileSize * 0.25;
    if (value >= 100) return tileSize * 0.3;
    if (value >= 10) return tileSize * 0.35;
    return tileSize * 0.4;
  }

  double _calculateArenaFontSize(int value, double tileSize) {
    if (value >= 10000) return tileSize * 0.20;
    if (value >= 1000) return tileSize * 0.27;
    if (value >= 100) return tileSize * 0.32;
    if (value >= 10) return tileSize * 0.38;
    return tileSize * 0.48;
  }
}
