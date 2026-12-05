import 'package:flutter/material.dart';

import '../localization/app_localizations.dart';
import 'click_sound.dart';

const _neonCyan = Color(0xFF38D9FF);
const _neonPurple = Color(0xFF2D7DD2);
const _dialogPanel = Color(0xF20B1020);
const _dialogSurface = Color(0xCC101827);
const _softText = Color(0xFFB8C5E0);

class HowToPlayDialog extends StatefulWidget {
  const HowToPlayDialog({
    this.showSkipButton = true,
    super.key,
  });

  final bool showSkipButton;

  @override
  State<HowToPlayDialog> createState() => _HowToPlayDialogState();
}

class _HowToPlayDialogState extends State<HowToPlayDialog> {
  late final PageController _pageController;
  int _pageIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<_GuidePageData> _pages(AppLocalizations l10n) {
    return [
      _GuidePageData(
        icon: Icons.grid_view_rounded,
        title: l10n.t('firstLaunch.boardsTitle'),
        description: l10n.t('firstLaunch.boardsDescription'),
      ),
      _GuidePageData(
        icon: Icons.assignment_turned_in_outlined,
        title: l10n.t('firstLaunch.missionsTitle'),
        description: l10n.t('firstLaunch.missionsDescription'),
      ),
      _GuidePageData(
        icon: Icons.storefront_outlined,
        title: l10n.t('firstLaunch.shopTitle'),
        description: l10n.t('firstLaunch.shopDescription'),
      ),
      _GuidePageData(
        icon: Icons.bolt_outlined,
        title: l10n.t('firstLaunch.powerUpsTitle'),
        description: l10n.t('firstLaunch.powerUpsDescription'),
      ),
      _GuidePageData(
        icon: Icons.card_giftcard_outlined,
        title: l10n.t('firstLaunch.rewardsTitle'),
        description: l10n.t('firstLaunch.rewardsDescription'),
      ),
    ];
  }

  void _close() {
    Navigator.of(context).pop();
  }

  void _next(List<_GuidePageData> pages) {
    if (_pageIndex == pages.length - 1) {
      _close();
      return;
    }

    _pageController.nextPage(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pages = _pages(l10n);
    final isLastPage = _pageIndex == pages.length - 1;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
        child: Container(
          decoration: BoxDecoration(
            color: _dialogPanel,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _neonCyan.withValues(alpha: 0.34)),
            boxShadow: [
              BoxShadow(
                color: _neonCyan.withValues(alpha: 0.16),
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
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                Positioned(
                  top: -80,
                  right: -70,
                  child: Container(
                    width: 170,
                    height: 170,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _neonPurple.withValues(alpha: 0.18),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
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
                                  color: _neonCyan.withValues(alpha: 0.34),
                                  blurRadius: 18,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.auto_awesome_rounded,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              l10n.t('firstLaunch.title'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Container(
                        height: 310,
                        decoration: BoxDecoration(
                          color: _dialogSurface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.10),
                          ),
                        ),
                        child: PageView.builder(
                          controller: _pageController,
                          itemCount: pages.length,
                          onPageChanged: (index) {
                            setState(() {
                              _pageIndex = index;
                            });
                          },
                          itemBuilder: (context, index) {
                            final page = pages[index];
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 22,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 74,
                                    height: 74,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _neonCyan.withValues(alpha: 0.10),
                                      border: Border.all(
                                        color:
                                            _neonCyan.withValues(alpha: 0.34),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color:
                                              _neonCyan.withValues(alpha: 0.16),
                                          blurRadius: 20,
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      page.icon,
                                      size: 38,
                                      color: _neonCyan,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  Text(
                                    page.title,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      fontSize: 20,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    page.description,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      height: 1.38,
                                      color: _softText,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var index = 0; index < pages.length; index++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: _pageIndex == index ? 24 : 8,
                              height: 8,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                color: _pageIndex == index
                                    ? _neonCyan
                                    : Colors.white.withValues(alpha: 0.20),
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: withClickSound(_close),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _softText,
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.18),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                              ),
                              child: Text(
                                widget.showSkipButton
                                    ? l10n.t('firstLaunch.skip')
                                    : l10n.t('common.close'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: withClickSound(() => _next(pages)),
                              style: ElevatedButton.styleFrom(
                                foregroundColor: Colors.white,
                                backgroundColor: _neonPurple,
                                elevation: 0,
                                shadowColor:
                                    _neonPurple.withValues(alpha: 0.40),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                              ),
                              child: Text(
                                isLastPage
                                    ? l10n.t('firstLaunch.start')
                                    : l10n.t('firstLaunch.next'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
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

class _GuidePageData {
  const _GuidePageData({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}
