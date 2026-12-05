import 'dart:math';

import 'package:flutter/material.dart';

import '../services/reward_draw_service.dart';
import 'coin_icon.dart';
import 'power_up_icon.dart';

class RewardWheelFace extends StatelessWidget {
  final double size;

  const RewardWheelFace({required this.size, super.key});

  @override
  Widget build(BuildContext context) {
    final radius = size / 2;
    final center = radius;
    final segmentAngle = 2 * pi / RewardDrawService.wheelPrizes.length;
    final labelWidth = radius * 0.68;
    final labelHeight = radius * 0.34;

    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: const RewardWheelPainter(),
          ),
          for (var index = 0;
              index < RewardDrawService.wheelPrizes.length;
              index++)
            Positioned(
              left: center +
                  cos(-pi / 2 + index * segmentAngle) * radius * 0.62 -
                  labelWidth / 2,
              top: center +
                  sin(-pi / 2 + index * segmentAngle) * radius * 0.62 -
                  labelHeight / 2,
              width: labelWidth,
              height: labelHeight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: RewardPrizeVisual(
                  prize: RewardDrawService.wheelPrizes[index],
                  iconSize: max(20, radius * 0.17),
                  textStyle: TextStyle(
                    color: Colors.white,
                    fontSize: max(13, radius * 0.095),
                    fontWeight: FontWeight.w800,
                    shadows: const [
                      Shadow(color: Colors.black54, blurRadius: 2),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class RewardPrizeVisual extends StatelessWidget {
  final RewardDrawPrize prize;
  final double iconSize;
  final TextStyle? textStyle;
  final bool showPlus;

  const RewardPrizeVisual({
    required this.prize,
    this.iconSize = 24,
    this.textStyle,
    this.showPlus = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (prize.coins > 0) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${showPlus ? '+' : ''}${prize.coins}', style: textStyle),
          const SizedBox(width: 4),
          CoinIcon(size: iconSize),
        ],
      );
    }
    if (prize.bombs > 0 && prize.undos > 0) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PowerUpIcon(type: PowerUpIconType.bomb, size: iconSize),
          const SizedBox(width: 3),
          Text(
            '+',
            style: textStyle ??
                const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(width: 3),
          PowerUpIcon(type: PowerUpIconType.undo, size: iconSize),
        ],
      );
    }
    return PowerUpIcon(
      type: prize.bombs > 0 ? PowerUpIconType.bomb : PowerUpIconType.undo,
      size: iconSize,
    );
  }
}

class RewardWheelPainter extends CustomPainter {
  static const List<Color> segmentColors = [
    Color(0xFFFFC107),
    Color(0xFF26A69A),
    Color(0xFF42A5F5),
    Color(0xFFFF7043),
    Color(0xFFAB47BC),
    Color(0xFF66BB6A),
    Color(0xFFEF5350),
  ];

  const RewardWheelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    final segmentAngle = 2 * pi / RewardDrawService.wheelPrizes.length;
    final startOffset = -pi / 2 - segmentAngle / 2;

    for (var index = 0; index < RewardDrawService.wheelPrizes.length; index++) {
      final startAngle = startOffset + index * segmentAngle;
      final paint = Paint()
        ..color = segmentColors[index % segmentColors.length]
        ..style = PaintingStyle.fill;
      canvas.drawArc(bounds, startAngle, segmentAngle, true, paint);
    }

    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(
        center, radius - borderPaint.strokeWidth / 2, borderPaint);

    final hubRadius = radius * 0.09;
    canvas.drawCircle(center, hubRadius, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      hubRadius,
      Paint()
        ..color = Colors.black26
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant RewardWheelPainter oldDelegate) => false;
}
