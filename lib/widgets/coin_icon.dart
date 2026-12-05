import 'package:flutter/material.dart';

class CoinIcon extends StatelessWidget {
  static const String assetPath = 'assets/moneta.png';

  final double size;

  const CoinIcon({
    super.key,
    this.size = 20,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Icon(
        Icons.monetization_on_outlined,
        size: size,
        color: Colors.amber.shade700,
      ),
    );
  }
}
