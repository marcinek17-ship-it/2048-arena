import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/ad_config.dart';
import '../localization/app_localizations.dart';
import '../services/ad_consent_manager.dart';
import '../services/sound_effects.dart';
import '../widgets/app_background.dart';
import '../widgets/click_sound.dart';
import '../widgets/game_feedback_toast.dart';
import '../widgets/how_to_play_dialog.dart';
import '../widgets/player_points_display.dart';

const String soundEnabledKey = 'globalSoundEnabled_v1';
const String soundVolumeKey = 'globalEffectsVolume_v1';
const String contactEmail = 'projectmstudio.contact@gmail.com';
const String privacyPolicyPlUrl =
    'https://sites.google.com/view/polityka-prywatnoscipl';
const String privacyPolicyEnUrl =
    'https://sites.google.com/view/privacypolicy2048fusion';
const String termsOfUsePlUrl =
    'https://sites.google.com/view/warunkiuzytkowania';
const String termsOfUseEnUrl = 'https://sites.google.com/view/tearmufuse';
const MethodChannel externalLinksChannel =
    MethodChannel('firstgame/external_links');

const _neonCyan = Color(0xFF38D9FF);
const _neonPurple = Color(0xFF2D7DD2);
const _glassPanel = Color(0xD90B213B);
const _softText = Color(0xFFB8C5E0);

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _soundEnabled = true;
  double _effectsVolume = 1.0;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final savedSoundEnabled = prefs.getBool(soundEnabledKey) ?? true;
    final savedVolume =
        prefs.getDouble(soundVolumeKey) ?? (savedSoundEnabled ? 1.0 : 0.0);
    if (!mounted) return;

    setState(() {
      _effectsVolume = savedSoundEnabled ? savedVolume.clamp(0.0, 1.0) : 0.0;
      _soundEnabled = _effectsVolume > 0;
    });
  }

  Future<void> _updateSoundVolume(double value) async {
    final volume = value.clamp(0.0, 1.0);
    final enabled = volume > 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(soundVolumeKey, volume);
    await prefs.setBool(soundEnabledKey, enabled);
    SoundEffects.updateEffectsVolume(volume);
    SoundEffects.updateSoundEnabled(enabled);
  }

  ThemeData _settingsNeonTheme(BuildContext context) {
    return Theme.of(context).copyWith(
      cardTheme: CardThemeData(
        color: _glassPanel,
        elevation: 0,
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: _neonCyan.withValues(alpha: 0.22),
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: _neonCyan,
        textColor: Colors.white,
        subtitleTextStyle: TextStyle(
          color: Colors.white.withValues(alpha: 0.66),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: Colors.white.withValues(alpha: 0.18),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: _neonCyan,
        inactiveTrackColor: Colors.white.withValues(alpha: 0.14),
        thumbColor: Colors.white,
        overlayColor: _neonCyan.withValues(alpha: 0.16),
        valueIndicatorColor: _neonPurple,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.t('settings.title')),
        backgroundColor: const Color(0xFF061426),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: withClickSound(() => Navigator.of(context).pop()),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12.0),
            child: PlayerPointsDisplay(),
          ),
        ],
      ),
      body: AppBackground(
        neonMode: true,
        showFloatingTiles: true,
        child: Theme(
          data: _settingsNeonTheme(context),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
            children: [
              _buildSettingsSectionTitle(
                  context, context.l10n.t('settings.sound')),
              _buildSoundPanel(context),
              const SizedBox(height: 10),
              _buildSettingsSectionTitle(
                  context, context.l10n.t('settings.help')),
              _buildPanel(
                children: [
                  _buildActionTile(
                    context: context,
                    icon: Icons.help_outline,
                    title: context.l10n.t('settings.howToPlay'),
                    subtitle: context.l10n.t('settings.howToPlaySubtitle'),
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (dialogContext) =>
                          const HowToPlayDialog(showSkipButton: false),
                    ),
                  ),
                  _buildPanelDivider(),
                  _buildActionTile(
                    context: context,
                    icon: Icons.info_outline,
                    title: context.l10n.t('settings.gameInfo'),
                    subtitle: context.l10n.t('settings.gameInfoSubtitle'),
                    onTap: () => _showInfoDialog(
                      context: context,
                      title: context.l10n.t('settings.gameInfo'),
                      content: context.l10n.t('settings.gameInfoContent'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _buildSettingsSectionTitle(
                  context, context.l10n.t('settings.links')),
              _buildPanel(
                children: [
                  _buildActionTile(
                    context: context,
                    icon: Icons.mail_outline,
                    title: context.l10n.t('settings.contact'),
                    subtitle: contactEmail,
                    onTap: () {
                      _openExternalLink(context, 'mailto:$contactEmail');
                    },
                  ),
                  _buildPanelDivider(),
                  _buildActionTile(
                    context: context,
                    icon: Icons.play_circle_outline,
                    title: 'YouTube',
                    subtitle: 'ProjectM Studio',
                    onTap: () {
                      _openExternalLink(
                        context,
                        'https://www.youtube.com/@ProjectM_Studio',
                      );
                    },
                  ),
                  _buildPanelDivider(),
                  _buildActionTile(
                    context: context,
                    icon: Icons.music_video_outlined,
                    title: 'TikTok',
                    subtitle: '@projectmstudio',
                    onTap: () {
                      _openExternalLink(
                        context,
                        'https://www.tiktok.com/@projectmstudio',
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _buildSettingsSectionTitle(
                context,
                context.l10n.t('settings.documents'),
              ),
              _buildPanel(
                children: [
                  if (AdsConfig.adsEnabled) ...[
                    _buildActionTile(
                      context: context,
                      icon: Icons.ads_click_outlined,
                      title: context.l10n.t('settings.adPrivacyOptions'),
                      subtitle:
                          context.l10n.t('settings.adPrivacyOptionsSubtitle'),
                      onTap: () => _showAdPrivacyOptions(context),
                    ),
                    _buildPanelDivider(),
                  ],
                  _buildActionTile(
                    context: context,
                    icon: Icons.privacy_tip_outlined,
                    title: context.l10n.t('settings.privacyPolicy'),
                    subtitle: context.l10n.t('settings.privacyPolicySubtitle'),
                    onTap: () {
                      _openExternalLink(
                        context,
                        context.l10n.isPl
                            ? privacyPolicyPlUrl
                            : privacyPolicyEnUrl,
                      );
                    },
                  ),
                  _buildPanelDivider(),
                  _buildActionTile(
                    context: context,
                    icon: Icons.article_outlined,
                    title: context.l10n.t('settings.terms'),
                    subtitle: context.l10n.t('settings.termsSubtitle'),
                    onTap: () {
                      _openExternalLink(
                        context,
                        context.l10n.isPl ? termsOfUsePlUrl : termsOfUseEnUrl,
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _buildSettingsSectionTitle(
                context,
                context.l10n.t('settings.version'),
              ),
              _buildPanel(
                children: [
                  _buildStaticTile(
                    icon: Icons.verified_outlined,
                    title: '2048 Fusion',
                    subtitle: 'ProjectM Studio',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSoundPanel(BuildContext context) {
    final percent = (_effectsVolume * 100).round();

    return _buildPanel(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Row(
            children: [
              _buildIconBubble(
                _soundEnabled
                    ? Icons.volume_up_outlined
                    : Icons.volume_off_outlined,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.t('settings.soundEffects'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      context.l10n.t('settings.soundEffectsDescription'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _softText,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _buildValuePill('$percent%'),
            ],
          ),
        ),
        Slider(
          value: _effectsVolume,
          onChanged: (value) {
            setState(() {
              _effectsVolume = value;
              _soundEnabled = value > 0;
            });
            _updateSoundVolume(value);
          },
          onChangeEnd: (value) {
            if (value > 0) {
              SoundEffects.playButtonClick();
            }
          },
        ),
      ],
    );
  }

  Widget _buildPanel({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: _glassPanel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _neonCyan.withValues(alpha: 0.20)),
        boxShadow: [
          BoxShadow(
            color: _neonPurple.withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }

  Widget _buildPanelDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Divider(
        height: 1,
        thickness: 1,
        color: Colors.white.withValues(alpha: 0.08),
      ),
    );
  }

  Widget _buildIconBubble(IconData icon) {
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _neonCyan.withValues(alpha: 0.12),
        border: Border.all(color: _neonCyan.withValues(alpha: 0.28)),
      ),
      child: Icon(icon, color: _neonCyan, size: 22),
    );
  }

  Widget _buildValuePill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _buildStaticTile({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          _buildIconBubble(icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _softText,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: withClickSound(onTap),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              _buildIconBubble(icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _softText,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: _softText),
            ],
          ),
        ),
      ),
    );
  }

  void _showInfoDialog({
    required BuildContext context,
    required String title,
    required String content,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xF20B1020),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: _neonCyan.withValues(alpha: 0.34),
                ),
                boxShadow: [
                  BoxShadow(
                    color: _neonPurple.withValues(alpha: 0.16),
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                              color: _neonCyan.withValues(alpha: 0.28),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.info_outline,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _glassPanel,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                    ),
                    child: Text(
                      content,
                      style: const TextStyle(
                        color: _softText,
                        fontSize: 14,
                        height: 1.42,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed:
                        withClickSound(() => Navigator.of(dialogContext).pop()),
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: _neonPurple,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: Text(
                      context.l10n.t('common.ok'),
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAdPrivacyOptions(BuildContext context) async {
    final shown = await AdConsentManager.showPrivacyOptionsForm();
    if (!context.mounted) return;

    if (!shown) {
      showGameFeedbackToast(
        context,
        type: GameFeedbackType.warning,
        icon: Icons.privacy_tip_outlined,
        message: context.l10n.t('settings.adPrivacyOptionsUnavailable'),
      );
    }
  }

  Future<void> _openExternalLink(BuildContext context, String url) async {
    try {
      final opened = await externalLinksChannel.invokeMethod<bool>(
            'openUrl',
            {'url': url},
          ) ??
          false;
      if (!opened && context.mounted) {
        _showLinkError(context);
      }
    } on PlatformException {
      if (context.mounted) {
        _showLinkError(context);
      }
    }
  }

  void _showLinkError(BuildContext context) {
    showGameFeedbackToast(
      context,
      type: GameFeedbackType.error,
      icon: Icons.link_off_outlined,
      message: AppLocalizations.of(context).t('settings.linkFailed'),
    );
  }

  Widget _buildSettingsSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 16,
        bottom: 8,
        left: 16,
        right: 16,
      ),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: _neonCyan,
          fontWeight: FontWeight.bold,
          fontSize: 14,
          letterSpacing: 0,
          shadows: [
            Shadow(color: _neonCyan.withValues(alpha: 0.45), blurRadius: 10),
          ],
        ),
      ),
    );
  }
}
