import 'package:flutter/material.dart';

enum GameFeedbackType { success, info, warning, error }

OverlayEntry? _activeGameFeedbackEntry;

void showGameFeedbackToast(
  BuildContext context, {
  required String message,
  GameFeedbackType type = GameFeedbackType.info,
  IconData? icon,
}) {
  if (message.trim().isEmpty) return;

  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  _activeGameFeedbackEntry?.remove();
  _activeGameFeedbackEntry = null;

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) {
      return _GameFeedbackToast(
        message: message,
        type: type,
        icon: icon ?? _defaultIcon(type),
        onFinished: () {
          if (_activeGameFeedbackEntry == entry) {
            _activeGameFeedbackEntry = null;
            entry.remove();
          }
        },
      );
    },
  );

  _activeGameFeedbackEntry = entry;
  overlay.insert(entry);
}

IconData _defaultIcon(GameFeedbackType type) {
  return switch (type) {
    GameFeedbackType.success => Icons.check_circle_outline,
    GameFeedbackType.info => Icons.info_outline,
    GameFeedbackType.warning => Icons.warning_amber_rounded,
    GameFeedbackType.error => Icons.error_outline,
  };
}

Color _backgroundColor(GameFeedbackType type) {
  return switch (type) {
    GameFeedbackType.success => Colors.green.shade700,
    GameFeedbackType.info => Colors.blueGrey.shade800,
    GameFeedbackType.warning => Colors.amber.shade800,
    GameFeedbackType.error => Colors.red.shade700,
  };
}

class _GameFeedbackToast extends StatefulWidget {
  const _GameFeedbackToast({
    required this.message,
    required this.type,
    required this.icon,
    required this.onFinished,
  });

  final String message;
  final GameFeedbackType type;
  final IconData icon;
  final VoidCallback onFinished;

  @override
  State<_GameFeedbackToast> createState() => _GameFeedbackToastState();
}

class _GameFeedbackToastState extends State<_GameFeedbackToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _slide;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );
    _fade = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 15,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 58),
      TweenSequenceItem(
        tween:
            Tween(begin: 1.0, end: 0.0).chain(CurveTween(curve: Curves.easeIn)),
        weight: 27,
      ),
    ]).animate(_controller);
    _slide = Tween<double>(begin: 16, end: 0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.94, end: 1.03)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.03, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 65,
      ),
    ]).animate(_controller);

    _controller
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onFinished();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom + 92;

    return Positioned(
      left: 18,
      right: 18,
      bottom: bottom,
      child: Material(
        type: MaterialType.transparency,
        child: IgnorePointer(
          child: DefaultTextStyle.merge(
            style: const TextStyle(decoration: TextDecoration.none),
            child: Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Opacity(
                    opacity: _fade.value,
                    child: Transform.translate(
                      offset: Offset(0, _slide.value),
                      child: Transform.scale(
                        scale: _scale.value,
                        child: child,
                      ),
                    ),
                  );
                },
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _backgroundColor(widget.type),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.85),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.28),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(widget.icon, color: Colors.white, size: 22),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            widget.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              decoration: TextDecoration.none,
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
        ),
      ),
    );
  }
}
