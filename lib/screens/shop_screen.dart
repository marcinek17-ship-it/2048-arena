import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../localization/app_localizations.dart';
import '../notifiers/player_points_notifier.dart';
import '../notifiers/power_up_inventory_notifier.dart';
import '../services/sound_effects.dart';
import '../widgets/app_background.dart';
import '../widgets/click_sound.dart';
import '../widgets/coin_icon.dart';
import '../widgets/coin_reward_feedback.dart';
import '../widgets/game_feedback_toast.dart';
import '../widgets/player_points_display.dart';
import '../widgets/power_up_icon.dart';
import '../widgets/shop_banner_ad.dart';
import '../widgets/shop_purchase_feedback.dart';

const _neonCyan = Color(0xFF38D9FF);
const _neonPurple = Color(0xFF2D7DD2);
const _glassPanel = Color(0xD90B213B);
const _glassTile = Color(0xE0182238);
const _softText = Color(0xFFB8C5E0);

enum ShopProductType { bomb, undo }

class PowerUpShopProduct {
  final String id;
  final String fallbackName;
  final int price;
  final int quantity;
  final ShopProductType type;

  const PowerUpShopProduct({
    required this.id,
    required this.fallbackName,
    required this.price,
    required this.quantity,
    required this.type,
  });
}

class ShopScreen extends StatelessWidget {
  final bool embedded;

  const ShopScreen({super.key, this.embedded = false});

  static const List<PowerUpShopProduct> _powerUps = [
    PowerUpShopProduct(
      id: 'bomb_1',
      fallbackName: 'Bomba x1',
      price: 100,
      quantity: 1,
      type: ShopProductType.bomb,
    ),
    PowerUpShopProduct(
      id: 'bomb_3',
      fallbackName: 'Pakiet x3 bomb',
      price: 250,
      quantity: 3,
      type: ShopProductType.bomb,
    ),
    PowerUpShopProduct(
      id: 'undo_1',
      fallbackName: 'Cofniecie x1',
      price: 70,
      quantity: 1,
      type: ShopProductType.undo,
    ),
    PowerUpShopProduct(
      id: 'undo_3',
      fallbackName: 'Pakiet x3 cofniec',
      price: 180,
      quantity: 3,
      type: ShopProductType.undo,
    ),
  ];

  Future<void> _buyPowerUp(
    BuildContext context,
    PowerUpShopProduct product,
  ) async {
    final points = context.read<PlayerPointsNotifier>();
    final inventory = context.read<PowerUpInventoryNotifier>();

    if (!points.spendPoints(product.price)) {
      showGameFeedbackToast(
        context,
        type: GameFeedbackType.warning,
        icon: Icons.monetization_on_outlined,
        message: context.l10n.missingPoints(product.price - points.points),
      );
      return;
    }

    switch (product.type) {
      case ShopProductType.bomb:
        await inventory.addBombs(product.quantity);
        break;
      case ShopProductType.undo:
        await inventory.addUndos(product.quantity);
        break;
    }

    if (!context.mounted) return;
    unawaited(SoundEffects.playPurchase());
    showCoinRewardFeedback(context, product.price, isSpend: true);
    showShopPurchaseFeedback(
      context,
      type: product.type == ShopProductType.bomb
          ? PowerUpIconType.bomb
          : PowerUpIconType.undo,
      quantity: product.quantity,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (embedded) {
      return AppBackground(
        neonMode: true,
        showFloatingTiles: true,
        child: _buildPowerUpsTab(context),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF061426),
      appBar: AppBar(
        title: Text(context.l10n.t('shop.title')),
        backgroundColor: const Color(0xFF061426),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: withClickSound(() => Navigator.of(context).pop()),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: PlayerPointsDisplay(),
          ),
        ],
      ),
      body: AppBackground(
        neonMode: true,
        showFloatingTiles: true,
        child: _buildPowerUpsTab(context),
      ),
      bottomNavigationBar: const ShopBannerAd(),
    );
  }

  Widget _buildPowerUpsTab(BuildContext context) {
    final inventory = context.watch<PowerUpInventoryNotifier>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _glassPanel,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _neonCyan.withValues(alpha: 0.22)),
            boxShadow: [
              BoxShadow(
                color: _neonCyan.withValues(alpha: 0.10),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: _buildInventoryValue(
                  context: context,
                  type: PowerUpIconType.bomb,
                  label: context.l10n.t('shop.bombs'),
                  value: inventory.bombs,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInventoryValue(
                  context: context,
                  type: PowerUpIconType.undo,
                  label: context.l10n.t('shop.undos'),
                  value: inventory.undos,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final product in _powerUps) _buildPowerUpCard(context, product),
      ],
    );
  }

  Widget _buildInventoryValue({
    required BuildContext context,
    required PowerUpIconType type,
    required String label,
    required int value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.92),
                  _neonCyan.withValues(alpha: 0.28),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: PowerUpInventoryIcon(type: type, count: value, size: 36),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '$value',
                  style: const TextStyle(
                    color: _softText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPowerUpCard(BuildContext context, PowerUpShopProduct product) {
    final points = context.watch<PlayerPointsNotifier>().points;
    final canAfford = points >= product.price;
    final productName =
        context.l10n.productName(product.id, product.fallbackName);

    final iconType = product.type == ShopProductType.bomb
        ? PowerUpIconType.bomb
        : PowerUpIconType.undo;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _glassTile,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: canAfford
              ? _neonCyan.withValues(alpha: 0.26)
              : Colors.white.withValues(alpha: 0.10),
        ),
        boxShadow: [
          BoxShadow(
            color: _neonPurple.withValues(alpha: canAfford ? 0.14 : 0.06),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: canAfford ? () => _buyPowerUp(context, product) : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.96),
                        _neonPurple.withValues(alpha: 0.26),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: PowerUpIcon(type: iconType, size: 42),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    productName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Opacity(
                  opacity: canAfford ? 1 : 0.46,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        colors: [_neonCyan, _neonPurple],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: TextButton.icon(
                      icon: const Icon(
                        Icons.shopping_cart_checkout_outlined,
                        size: 18,
                      ),
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${product.price}'),
                          const SizedBox(width: 4),
                          const CoinIcon(size: 18),
                        ],
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        disabledForegroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      onPressed: canAfford
                          ? () => _buyPowerUp(context, product)
                          : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
