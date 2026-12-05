import 'package:flutter/material.dart';

import 'power_up_icon.dart';

OverlayEntry? _activeShopPurchaseEntry;

void showShopPurchaseFeedback(
  BuildContext context, {
  required PowerUpIconType type,
  required int quantity,
}) {
  if (quantity <= 0) return;

  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  _activeShopPurchaseEntry?.remove();
  _activeShopPurchaseEntry = null;

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) {
      return _ShopPurchaseFeedback(
        type: type,
        quantity: quantity,
        onFinished: () {
          if (_activeShopPurchaseEntry == entry) {
            _activeShopPurchaseEntry = null;
            entry.remove();
          }
        },
      );
    },
  );

  _activeShopPurchaseEntry = entry;
  overlay.insert(entry);
}

class _ShopPurchaseFeedback extends StatefulWidget {
  const _ShopPurchaseFeedback({
    required this.type,
    required this.quantity,
    required this.onFinished,
  });

  final PowerUpIconType type;
  final int quantity;
  final VoidCallback onFinished;

  @override
  State<_ShopPurchaseFeedback> createState() => _ShopPurchaseFeedbackState();
}

class _ShopPurchaseFeedbackState extends State<_ShopPurchaseFeedback>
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
      duration: const Duration(milliseconds: 1150),
    );
    _fade = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 18,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 50),
      TweenSequenceItem(
        tween:
            Tween(begin: 1.0, end: 0.0).chain(CurveTween(curve: Curves.easeIn)),
        weight: 32,
      ),
    ]).animate(_controller);
    _slide = Tween<double>(begin: -10, end: 0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.9, end: 1.06)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.06, end: 1.0)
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
    final top = MediaQuery.paddingOf(context).top + kToolbarHeight + 74;
    final left = widget.type == PowerUpIconType.bomb ? 22.0 : null;
    final right = widget.type == PowerUpIconType.undo ? 22.0 : null;

    return Positioned(
      top: top,
      left: left,
      right: right,
      child: Material(
        type: MaterialType.transparency,
        child: IgnorePointer(
          child: DefaultTextStyle.merge(
            style: const TextStyle(decoration: TextDecoration.none),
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
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.grey.shade300, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.26),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PowerUpIcon(type: widget.type, size: 28),
                      const SizedBox(width: 6),
                      Text(
                        '+${widget.quantity}',
                        style: TextStyle(
                          color: Colors.green.shade700,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          decoration: TextDecoration.none,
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
    );
  }
}
