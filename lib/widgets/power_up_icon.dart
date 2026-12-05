import 'package:flutter/material.dart';

enum PowerUpIconType { bomb, undo }

extension PowerUpIconTypeAsset on PowerUpIconType {
  String get assetPath => switch (this) {
        PowerUpIconType.bomb => 'assets/cards_stack_cross.png',
        PowerUpIconType.undo => 'assets/cards_take.png',
      };
}

class PowerUpIcon extends StatelessWidget {
  static const Color defaultColor = Color(0xFF20252A);

  final PowerUpIconType type;
  final double size;
  final Color color;

  const PowerUpIcon({
    required this.type,
    this.size = 36,
    this.color = defaultColor,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      type.assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      color: color,
      colorBlendMode: BlendMode.srcIn,
      errorBuilder: (_, __, ___) => Icon(
        type == PowerUpIconType.bomb ? Icons.close : Icons.undo,
        size: size,
        color: color,
      ),
    );
  }
}

class PowerUpInventoryIcon extends StatelessWidget {
  final PowerUpIconType type;
  final int count;
  final double size;
  final int? roundUsesLeft;
  final int? roundLimit;

  const PowerUpInventoryIcon({
    required this.type,
    required this.count,
    this.size = 40,
    this.roundUsesLeft,
    this.roundLimit,
    super.key,
  }) : assert(
          (roundUsesLeft == null && roundLimit == null) ||
              (roundUsesLeft != null && roundLimit != null),
        );

  @override
  Widget build(BuildContext context) {
    final safeCount = count < 0 ? 0 : count;
    final countLabel = safeCount > 99 ? '99+' : '$safeCount';
    final badgeColor =
        safeCount == 0 ? Colors.red.shade700 : Colors.green.shade700;

    return SizedBox(
      width: size + 10,
      height: size + 8,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          PowerUpIcon(type: type, size: size),
          if (roundUsesLeft != null && roundLimit != null)
            Positioned(
              left: 0,
              bottom: 0,
              child: Container(
                constraints: const BoxConstraints(minWidth: 25, minHeight: 20),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: roundUsesLeft! > 0
                      ? Colors.amber.shade800
                      : Colors.grey.shade700,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white, width: 1.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: Text(
                  '$roundUsesLeft/$roundLimit',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
              ),
            ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 3,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                countLabel,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
