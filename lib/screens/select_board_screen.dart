import 'package:flutter/material.dart';

import '../localization/app_localizations.dart';
import '../main.dart';
import '../services/game_logic_manager.dart';
import '../widgets/app_background.dart';
import '../widgets/click_sound.dart';
import '../widgets/player_points_display.dart';

const _neonCyan = Color(0xFF38D9FF);
const _neonPurple = Color(0xFF2D7DD2);
const _glassPanel = Color(0xD90B213B);

class SelectBoardScreen extends StatelessWidget {
  const SelectBoardScreen({super.key});

  void _openBoard(
    BuildContext context,
    int boardSize, {
    ThreeByThreeDifficulty difficulty = ThreeByThreeDifficulty.easy,
  }) {
    Navigator.of(context).pushNamed(
      AppRoutes.game,
      arguments: {
        'boardSize': boardSize,
        'threeByThreeDifficulty': difficulty.storageKey,
      },
    );
  }

  Future<void> _show3x3DifficultyDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF0B213B),
        title: Text(context.l10n.t('board.choose3x3')),
        titleTextStyle: const TextStyle(
          color: _neonCyan,
          fontSize: 22,
          fontWeight: FontWeight.w900,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildDifficultyButton(
              dialogContext,
              context,
              difficulty: ThreeByThreeDifficulty.easy,
              color: Colors.amber,
            ),
            const SizedBox(height: 10),
            _buildDifficultyButton(
              dialogContext,
              context,
              difficulty: ThreeByThreeDifficulty.medium,
              color: Colors.orange,
            ),
            const SizedBox(height: 10),
            _buildDifficultyButton(
              dialogContext,
              context,
              difficulty: ThreeByThreeDifficulty.hard,
              color: Colors.red,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDifficultyButton(
    BuildContext dialogContext,
    BuildContext screenContext, {
    required ThreeByThreeDifficulty difficulty,
    required Color color,
  }) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      onPressed: withClickSound(() {
        Navigator.of(dialogContext).pop();
        _openBoard(screenContext, 3, difficulty: difficulty);
      }),
      child: Text(
        '${difficulty.label} - ${screenContext.l10n.targetScoreLabel(difficulty.targetScore)}',
      ),
    );
  }

  Widget _buildBoardButton(
    BuildContext context,
    String label,
    int boardSize, {
    bool enabled = true,
  }) {
    final labelText =
        enabled ? label : '$label (${context.l10n.t('board.soon')})';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: enabled
            ? const LinearGradient(
                colors: [Color(0xFFECFEFF), Color(0xFFC4B5FD)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: enabled ? null : Colors.white.withValues(alpha: 0.12),
        border: Border.all(
          color: enabled
              ? _neonCyan.withValues(alpha: 0.46)
              : Colors.white.withValues(alpha: 0.16),
        ),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: _neonPurple.withValues(alpha: 0.26),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: enabled ? Colors.black87 : Colors.white54,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(vertical: 20.0, horizontal: 16),
          textStyle: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.0),
          ),
          elevation: 0,
        ),
        onPressed: enabled
            ? withClickSound(() {
                if (boardSize == 3) {
                  _show3x3DifficultyDialog(context);
                } else {
                  _openBoard(context, boardSize);
                }
              })
            : null,
        child: Text(labelText),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.t('board.title')),
        backgroundColor: const Color(0xFF061426),
        foregroundColor: Colors.white,
        elevation: 0,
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
        neonMode: true,
        showFloatingTiles: true,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _glassPanel,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _neonCyan.withValues(alpha: 0.26)),
                boxShadow: [
                  BoxShadow(
                    color: _neonCyan.withValues(alpha: 0.12),
                    blurRadius: 26,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    context.l10n.t('board.chooseDifficulty'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: _neonCyan,
                      shadows: [
                        Shadow(
                          color: _neonCyan.withValues(alpha: 0.65),
                          blurRadius: 14,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  _buildBoardButton(
                    context,
                    '3x3',
                    3,
                  ),
                  const SizedBox(height: 16),
                  _buildBoardButton(
                    context,
                    '4x4',
                    4,
                  ),
                  const SizedBox(height: 16),
                  _buildBoardButton(
                    context,
                    '5x5',
                    5,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
