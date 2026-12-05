import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../notifiers/background_theme_notifier.dart';

class AppBackground extends StatelessWidget {
  final Widget child;
  final bool neonMode;
  final bool showFloatingTiles;

  const AppBackground({
    super.key,
    required this.child,
    this.neonMode = false,
    this.showFloatingTiles = false,
  });

  @override
  Widget build(BuildContext context) {
    final background = context.watch<BackgroundThemeNotifier>();
    final gradient = neonMode
        ? const LinearGradient(
            colors: [Color(0xFF061426), Color(0xFF0A2A4A)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          )
        : background.backgroundGradient;

    return Container(
      decoration: BoxDecoration(gradient: gradient),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (showFloatingTiles) const _FloatingTilesLayer(),
          child,
        ],
      ),
    );
  }
}

class _FloatingTilesLayer extends StatefulWidget {
  const _FloatingTilesLayer();

  @override
  State<_FloatingTilesLayer> createState() => _FloatingTilesLayerState();
}

class _FloatingTilesLayerState extends State<_FloatingTilesLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_FloatingTileSpec> _tiles;
  final _random = Random(2048);
  static const _labels = ['2', '4', '8', '16', '32', '64', '128'];

  @override
  void initState() {
    super.initState();
    _tiles = List.generate(18, (index) {
      return _FloatingTileSpec(
        label: _labels[index % _labels.length],
        xFactor: _random.nextDouble(),
        startFactor: _random.nextDouble(),
        speed: 0.12 + _random.nextDouble() * 0.18,
        size: 30 + _random.nextDouble() * 26,
        opacity: 0.08 + _random.nextDouble() * 0.14,
        rotation: (_random.nextDouble() - 0.5) * 0.5,
      );
    });
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  children: [
                    for (final tile in _tiles)
                      Positioned(
                        left: tile.xFactor * constraints.maxWidth,
                        top: ((tile.startFactor +
                                        _controller.value * tile.speed) %
                                    1.16) *
                                constraints.maxHeight -
                            80,
                        child: Transform.rotate(
                          angle: tile.rotation +
                              sin(_controller.value * pi * 2) * 0.08,
                          child: Opacity(
                            opacity: tile.opacity,
                            child: Container(
                              width: tile.size,
                              height: tile.size,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                color: const Color(0xFF0B213B),
                                border: Border.all(
                                  color: const Color(0xFF38D9FF)
                                      .withValues(alpha: 0.55),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF38D9FF)
                                        .withValues(alpha: 0.22),
                                    blurRadius: 14,
                                  ),
                                ],
                              ),
                              child: Text(
                                tile.label,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontWeight: FontWeight.w900,
                                  fontSize: tile.size * 0.34,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _FloatingTileSpec {
  const _FloatingTileSpec({
    required this.label,
    required this.xFactor,
    required this.startFactor,
    required this.speed,
    required this.size,
    required this.opacity,
    required this.rotation,
  });

  final String label;
  final double xFactor;
  final double startFactor;
  final double speed;
  final double size;
  final double opacity;
  final double rotation;
}
