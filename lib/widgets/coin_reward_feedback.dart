import 'package:flutter/material.dart';

import 'coin_icon.dart';

OverlayEntry? _activeCoinRewardEntry;

void showCoinRewardFeedback(
  BuildContext context,
  int amount, {
  bool isSpend = false,
}) {
  if (amount <= 0) return;

  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  _activeCoinRewardEntry?.remove();
  _activeCoinRewardEntry = null;

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) {
      return _CoinRewardFeedback(
        amount: amount,
        isSpend: isSpend,
        onFinished: () {
          if (_activeCoinRewardEntry == entry) {
            _activeCoinRewardEntry = null;
            entry.remove();
          }
        },
      );
    },
  );

  _activeCoinRewardEntry = entry;
  overlay.insert(entry);
}

class _CoinRewardFeedback extends StatefulWidget {
  const _CoinRewardFeedback({
    required this.amount,
    required this.isSpend,
    required this.onFinished,
  });

  final int amount;
  final bool isSpend;
  final VoidCallback onFinished;

  @override
  State<_CoinRewardFeedback> createState() => _CoinRewardFeedbackState();
}

class _CoinRewardFeedbackState extends State<_CoinRewardFeedback>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _moveUp;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    );
    _fade = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 18,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 48),
      TweenSequenceItem(
        tween:
            Tween(begin: 1.0, end: 0.0).chain(CurveTween(curve: Curves.easeIn)),
        weight: 34,
      ),
    ]).animate(_controller);
    _moveUp = Tween<double>(begin: 0, end: -34).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.85, end: 1.12)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.12, end: 1.0)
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
    final top = MediaQuery.paddingOf(context).top + 9;

    final backgroundColor =
        widget.isSpend ? Colors.red.shade700 : Colors.green.shade600;
    final sign = widget.isSpend ? '-' : '+';

    return Positioned(
      top: top,
      right: 86,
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
                    offset: Offset(0, _moveUp.value),
                    child: Transform.scale(
                      scale: _scale.value,
                      child: child,
                    ),
                  ),
                );
              },
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CoinIcon(size: 20),
                      const SizedBox(width: 5),
                      Text(
                        '$sign${widget.amount}',
                        style: const TextStyle(
                          color: Colors.white,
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
