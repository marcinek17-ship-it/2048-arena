import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../localization/app_localizations.dart';
import '../notifiers/player_points_notifier.dart';
import '../screens/reward_draw_dialog.dart';
import 'click_sound.dart';
import 'coin_icon.dart';
import 'reward_wheel.dart';

class PlayerPointsDisplay extends StatelessWidget {
  final bool showIcon;
  final double iconSize;
  final TextStyle? textStyle;

  const PlayerPointsDisplay({
    super.key,
    this.showIcon = true,
    this.iconSize = 20.0,
    this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    final playerPoints = context.watch<PlayerPointsNotifier>().points;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          key: const Key('player_points_balance'),
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
          margin: const EdgeInsets.only(left: 8.0),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20.0),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showIcon) CoinIcon(size: iconSize),
              if (showIcon) const SizedBox(width: 6),
              Text(
                '$playerPoints',
                style: textStyle ??
                    TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: Theme.of(context)
                              .appBarTheme
                              .titleTextStyle
                              ?.fontSize ??
                          16,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 3),
        Tooltip(
          message: context.l10n.t('reward.drawTooltip'),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: const Key('reward_draw_button'),
              customBorder: const CircleBorder(),
              onTap: withClickSound(() => showRewardDrawDialog(context)),
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size.square(27),
                      painter: const RewardWheelPainter(),
                    ),
                    const Positioned(
                      top: -7,
                      child: Icon(
                        Icons.arrow_drop_down,
                        size: 15,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}
