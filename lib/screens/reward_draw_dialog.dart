import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/ad_config.dart';
import '../localization/app_localizations.dart';
import '../notifiers/player_points_notifier.dart';
import '../notifiers/power_up_inventory_notifier.dart';
import '../services/ad_manager.dart';
import '../services/daily_spin_tracker.dart';
import '../services/mission_manager.dart';
import '../services/reward_draw_service.dart';
import '../services/sound_effects.dart';
import '../widgets/click_sound.dart';
import '../widgets/game_feedback_toast.dart';
import '../widgets/reward_wheel.dart';

const _neonCyan = Color(0xFF38D9FF);
const _neonPurple = Color(0xFF2D7DD2);
const _glassPanel = Color(0xD90B213B);
const _softText = Color(0xFFB8C5E0);

Future<void> showRewardDrawDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const RewardDrawDialog(),
  );
}

class RewardDrawDialog extends StatefulWidget {
  const RewardDrawDialog({super.key});

  @override
  State<RewardDrawDialog> createState() => _RewardDrawDialogState();
}

class _RewardDrawDialogState extends State<RewardDrawDialog>
    with SingleTickerProviderStateMixin {
  final RewardDrawService _drawService = RewardDrawService();
  final DailySpinTracker _dailySpinTracker = DailySpinTracker();
  final Random _random = Random();

  late final AnimationController _wheelController;
  Animation<double>? _wheelAnimation;
  double _wheelRotation = 0;
  bool _isDrawing = false;
  RewardDrawPrize? _rewardOverlayPrize;
  DailySpinStatus? _dailySpinStatus;
  Timer? _midnightTimer;

  @override
  void initState() {
    super.initState();
    _wheelController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..addListener(() {
        final animation = _wheelAnimation;
        if (animation != null && mounted) {
          setState(() => _wheelRotation = animation.value);
        }
      });
    unawaited(_loadDailySpinStatus());
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    _wheelController.dispose();
    super.dispose();
  }

  Future<void> _loadDailySpinStatus() async {
    final status = await _dailySpinTracker.load();
    if (!mounted) return;
    setState(() => _dailySpinStatus = status);
    _scheduleMidnightRefresh();
  }

  void _scheduleMidnightRefresh() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _midnightTimer = Timer(
      nextMidnight.difference(now) + const Duration(milliseconds: 100),
      _loadDailySpinStatus,
    );
  }

  Future<void> _useFreeDailySpin() async {
    final status = _dailySpinStatus;
    if (_isDrawing || status == null || status.freeSpinUsed) return;
    final updatedStatus = await _dailySpinTracker.useFreeSpin();
    if (!mounted) return;
    setState(() => _dailySpinStatus = updatedStatus);
    await _drawPrize();
  }

  Future<void> _useAdDailySpin() async {
    final status = _dailySpinStatus;
    if (_isDrawing || status == null || status.adSpinUsed) return;

    final adManager = context.read<AdManager>();
    if (!adManager.isRewardedAdReady(RewardedAdPlacement.dailySpin)) {
      adManager.loadRewardedAd(RewardedAdPlacement.dailySpin);
      showGameFeedbackToast(
        context,
        type: GameFeedbackType.warning,
        icon: Icons.ondemand_video_rounded,
        message: context.l10n.t('ads.notReady'),
      );
      return;
    }

    final watched = await adManager.showRewardedAd(
      context,
      placement: RewardedAdPlacement.dailySpin,
      onAdDismissedOrFailed: () {},
    );
    if (!mounted || !watched) return;

    context.read<MissionManager>().recordAdWatched();
    final updatedStatus = await _dailySpinTracker.useAdSpin();
    if (!mounted) return;
    setState(() => _dailySpinStatus = updatedStatus);
    await _drawPrize();
  }

  Future<void> _drawPrize() async {
    if (_isDrawing) return;

    final prize = _drawService.draw();
    final prizeIndex = RewardDrawService.wheelPrizes.indexOf(prize);
    final segmentAngle = 2 * pi / RewardDrawService.wheelPrizes.length;
    final centerOffset = (_random.nextDouble() - 0.5) * segmentAngle * 0.5;
    final desiredRotation = -prizeIndex * segmentAngle + centerOffset;
    final normalizedCurrent = _wheelRotation % (2 * pi);
    final normalizedDesired = desiredRotation % (2 * pi);
    final alignmentDelta =
        (normalizedDesired - normalizedCurrent + 2 * pi) % (2 * pi);
    final fullTurns = 5 + _random.nextInt(3);
    final targetRotation = _wheelRotation + fullTurns * 2 * pi + alignmentDelta;

    setState(() {
      _isDrawing = true;
      _rewardOverlayPrize = null;
      _wheelAnimation = Tween<double>(
        begin: _wheelRotation,
        end: targetRotation,
      ).animate(
        CurvedAnimation(
          parent: _wheelController,
          curve: Curves.easeOutCubic,
        ),
      );
    });

    await _wheelController.forward(from: 0);
    if (!mounted) return;

    final points = context.read<PlayerPointsNotifier>();
    final inventory = context.read<PowerUpInventoryNotifier>();
    if (prize.coins > 0) points.addPoints(prize.coins);
    if (prize.bombs > 0) await inventory.addBombs(prize.bombs);
    if (prize.undos > 0) await inventory.addUndos(prize.undos);
    if (!mounted) return;

    unawaited(SoundEffects.playCollect());
    setState(() {
      _isDrawing = false;
      _rewardOverlayPrize = prize;
    });

    await Future<void>.delayed(const Duration(milliseconds: 1250));
    if (mounted && _rewardOverlayPrize == prize) {
      setState(() => _rewardOverlayPrize = null);
    }
  }

  void _handleCenterSpinPressed() {
    final status = _dailySpinStatus;
    if (_isDrawing || status == null) return;

    if (!status.freeSpinUsed) {
      unawaited(_useFreeDailySpin());
      return;
    }

    if (AdsConfig.adsEnabled && !status.adSpinUsed) {
      _showAdSpinConfirmation();
      return;
    }

    showGameFeedbackToast(
      context,
      type: GameFeedbackType.info,
      icon: Icons.event_repeat_outlined,
      message: context.l10n.t('reward.comeBackTomorrow'),
    );
  }

  void _showAdSpinConfirmation() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xF20B1020),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _neonCyan.withValues(alpha: 0.34)),
              boxShadow: [
                BoxShadow(
                  color: _neonPurple.withValues(alpha: 0.16),
                  blurRadius: 28,
                  spreadRadius: 1,
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.42),
                  blurRadius: 32,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(
                          colors: [_neonCyan, _neonPurple],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _neonCyan.withValues(alpha: 0.28),
                            blurRadius: 18,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.ondemand_video_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        context.l10n.t('reward.adConfirmTitle'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _glassPanel,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                  ),
                  child: Text(
                    context.l10n.t('reward.adConfirmContent'),
                    style: const TextStyle(
                      color: _softText,
                      fontSize: 14,
                      height: 1.42,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: withClickSound(
                          () => Navigator.of(dialogContext).pop(),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _softText,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        child: Text(
                          context.l10n.t('common.cancel'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: withClickSound(() {
                          Navigator.of(dialogContext).pop();
                          unawaited(_useAdDailySpin());
                        }),
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: _neonPurple,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        child: Text(
                          context.l10n.t('common.ok'),
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCenterSpinButton(BuildContext context) {
    final status = _dailySpinStatus;
    IconData? icon;
    bool disabled = false;

    if (status == null || _isDrawing) {
      disabled = true;
    } else if (!status.freeSpinUsed) {
      icon = null;
    } else if (AdsConfig.adsEnabled && !status.adSpinUsed) {
      icon = Icons.ondemand_video_rounded;
    } else {
      icon = null;
    }

    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.35),
      child: InkResponse(
        key: const Key('reward_wheel_center_button'),
        customBorder: const CircleBorder(),
        onTap: disabled ? null : withClickSound(_handleCenterSpinPressed),
        child: Container(
          width: 92,
          height: 92,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.teal.shade700, width: 2),
          ),
          child: status == null || _isDrawing
              ? Center(
                  child: SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.teal.shade700,
                    ),
                  ),
                )
              : icon == null
                  ? const SizedBox.shrink()
                  : Icon(icon, color: Colors.teal.shade800, size: 34),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final availableWidth = MediaQuery.sizeOf(context).width - 96;
    final wheelSize = min(300.0, max(210.0, availableWidth));

    return PopScope(
      canPop: !_isDrawing,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(18),
        child: SizedBox(
          width: wheelSize,
          height: wheelSize + 18,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: 18,
                child: Transform.rotate(
                  angle: _wheelRotation,
                  child: RewardWheelFace(size: wheelSize),
                ),
              ),
              const Positioned(
                top: -10,
                child: Icon(
                  Icons.arrow_drop_down,
                  size: 48,
                  color: Colors.black87,
                ),
              ),
              Positioned(
                top: 18 + wheelSize / 2 - 46,
                child: _buildCenterSpinButton(context),
              ),
              Positioned(
                top: 18,
                child: IgnorePointer(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: _rewardOverlayPrize == null
                        ? SizedBox.square(
                            key: const ValueKey('no_reward'),
                            dimension: wheelSize,
                          )
                        : Container(
                            key: ValueKey(_rewardOverlayPrize!.id),
                            width: wheelSize,
                            height: wheelSize,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.black.withValues(alpha: 0.3),
                            ),
                            child: Container(
                              constraints: BoxConstraints(
                                maxWidth: wheelSize * 0.72,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.shade600,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.25),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: RewardPrizeVisual(
                                  prize: _rewardOverlayPrize!,
                                  iconSize: 48,
                                  showPlus: true,
                                  textStyle: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
