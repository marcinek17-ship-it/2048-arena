import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

import '../localization/app_localizations.dart';
import '../services/sound_effects.dart';
import '../services/game_logic_manager.dart';
import '../services/mission_manager.dart';
import '../theme/mission_colors.dart';
import '../widgets/app_background.dart';
import '../widgets/click_sound.dart';
import '../widgets/coin_reward_feedback.dart';
import '../widgets/coin_icon.dart';
import '../widgets/player_points_display.dart';

const _neonCyan = Color(0xFF38D9FF);
const _neonPurple = Color(0xFF2D7DD2);
const _glassPanel = Color(0xD90B213B);
const _glassTile = Color(0xE0182238);
const _softText = Color(0xFFB8C5E0);

EdgeInsets _missionListPadding(BuildContext context) {
  final safeBottom = MediaQuery.viewPaddingOf(context).bottom;
  final bottomPadding = safeBottom + 88;
  return EdgeInsets.fromLTRB(
      12, 12, 12, bottomPadding < 96 ? 96 : bottomPadding);
}

class _MissionNeonDialog extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget content;
  final List<Widget> actions;

  const _MissionNeonDialog({
    required this.icon,
    required this.title,
    required this.content,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xF20B1020),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _neonCyan.withValues(alpha: 0.34)),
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
                    child: Icon(icon, color: Colors.white),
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
                child: content,
              ),
              const SizedBox(height: 18),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }
}

ButtonStyle _missionDialogButtonStyle({bool primary = true}) {
  if (primary) {
    return ElevatedButton.styleFrom(
      foregroundColor: Colors.white,
      backgroundColor: _neonPurple,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
    );
  }

  return OutlinedButton.styleFrom(
    foregroundColor: _softText,
    side: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
  );
}

class _BoardChoiceButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _BoardChoiceButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: withClickSound(onTap),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _neonCyan.withValues(alpha: 0.22)),
          boxShadow: [
            BoxShadow(
              color: _neonCyan.withValues(alpha: 0.08),
              blurRadius: 16,
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _neonCyan.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _neonCyan.withValues(alpha: 0.20)),
              ),
              child: Icon(icon, color: _neonCyan),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: _softText),
          ],
        ),
      ),
    );
  }
}

class MissionsScreen extends StatelessWidget {
  final MissionCategoryType selectedCategoryType;
  final bool embedded;

  const MissionsScreen({
    super.key,
    this.selectedCategoryType = MissionCategoryType.daily,
    this.embedded = false,
  });

  int get _initialTabIndex {
    switch (selectedCategoryType) {
      case MissionCategoryType.daily:
        return 0;
      case MissionCategoryType.general:
        return 0;
      case MissionCategoryType.board3x3:
        return 1;
      case MissionCategoryType.board4x4:
        return 2;
      case MissionCategoryType.board5x5:
        return 3;
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      initialIndex: _initialTabIndex,
      child: embedded ? _buildEmbeddedContent(context) : _buildScreen(context),
    );
  }

  Widget _buildScreen(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF061426),
      appBar: AppBar(
        title: Text(context.l10n.t('missions.title')),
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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(66),
          child: _buildCategoryTabs(context),
        ),
      ),
      body: const AppBackground(
        neonMode: true,
        showFloatingTiles: true,
        child: TabBarView(
          children: [
            _MissionTab(categoryType: MissionCategoryType.daily),
            _MissionTab(categoryType: MissionCategoryType.board3x3),
            _MissionTab(categoryType: MissionCategoryType.board4x4),
            _MissionTab(categoryType: MissionCategoryType.board5x5),
          ],
        ),
      ),
    );
  }

  Widget _buildEmbeddedContent(BuildContext context) {
    return Column(
      children: [
        _buildCategoryTabs(context),
        const Expanded(
          child: AppBackground(
            neonMode: true,
            showFloatingTiles: true,
            child: TabBarView(
              children: [
                _MissionTab(categoryType: MissionCategoryType.daily),
                _MissionTab(categoryType: MissionCategoryType.board3x3),
                _MissionTab(categoryType: MissionCategoryType.board4x4),
                _MissionTab(categoryType: MissionCategoryType.board5x5),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryTabs(BuildContext context) {
    return Container(
      height: 54,
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xE0101727),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
        ),
        boxShadow: [
          BoxShadow(
            color: _neonPurple.withValues(alpha: 0.10),
            blurRadius: 20,
          ),
        ],
      ),
      child: TabBar(
        isScrollable: false,
        dividerColor: Colors.transparent,
        labelPadding: EdgeInsets.zero,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
            colors: [_neonCyan, _neonPurple],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: _neonCyan.withValues(alpha: 0.22),
              blurRadius: 12,
            ),
          ],
        ),
        labelColor: Colors.white,
        unselectedLabelColor: _softText,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        tabs: [
          _MissionCategoryTab(
            label: context.l10n.t('missions.daily'),
          ),
          const _MissionCategoryTab(label: '3x3'),
          const _MissionCategoryTab(label: '4x4'),
          const _MissionCategoryTab(label: '5x5'),
        ],
      ),
    );
  }
}

class _MissionCategoryTab extends StatelessWidget {
  final String label;

  const _MissionCategoryTab({required this.label});

  @override
  Widget build(BuildContext context) {
    return Tab(
      height: 46,
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.fade,
        softWrap: false,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _MissionTab extends StatelessWidget {
  final MissionCategoryType categoryType;

  const _MissionTab({required this.categoryType});

  @override
  Widget build(BuildContext context) {
    final missions =
        context.watch<MissionManager>().getMissionsForCategory(categoryType);

    if (categoryType == MissionCategoryType.daily) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<MissionManager>().refreshDailyMissionsIfNeeded();
      });
      return missions.isEmpty
          ? Center(
              child: Text(
                context.l10n.t('missions.empty'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            )
          : _DailyMissionList(missions: missions);
    }

    if (missions.isEmpty) {
      return Center(
        child: Text(
          context.l10n.t('missions.empty'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      );
    }

    return _MissionList(
      missions: missions,
      useNeonCards: categoryType == MissionCategoryType.board3x3 ||
          categoryType == MissionCategoryType.board4x4 ||
          categoryType == MissionCategoryType.board5x5,
    );
  }
}

class _DailyMissionList extends StatelessWidget {
  final List<Mission> missions;

  const _DailyMissionList({required this.missions});

  void _showInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => _MissionNeonDialog(
        icon: Icons.today_outlined,
        title: context.l10n.t('missions.dailyInfoTitle'),
        content: Text(
          context.l10n.t('missions.dailyInfoContent'),
          style: const TextStyle(
            color: _softText,
            fontSize: 14,
            height: 1.42,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: withClickSound(() => Navigator.of(dialogContext).pop()),
            style: _missionDialogButtonStyle(),
            child: Text(
              context.l10n.t('common.understand'),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final randomMissions = missions.where((mission) => !mission.isFixedDaily);
    final fixed4x4 = missions.where(
      (mission) => mission.isFixedDaily && mission.id.contains('_4x4_'),
    );
    final fixed5x5 = missions.where(
      (mission) => mission.isFixedDaily && mission.id.contains('_5x5_'),
    );

    return ListView(
      padding: _missionListPadding(context),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (kDebugMode)
              IconButton(
                onPressed: withClickSound(
                  () => context
                      .read<MissionManager>()
                      .rerollDailyMissionsForTesting(),
                ),
                icon: const Icon(Icons.shuffle_outlined),
                tooltip: context.l10n.t('missions.rerollDebug'),
              ),
            IconButton(
              onPressed: withClickSound(() => _showInfo(context)),
              icon: const Icon(Icons.help_outline),
              tooltip: context.l10n.t('missions.dailyHelpTooltip'),
            ),
          ],
        ),
        _MissionSection(
          title: context.l10n.t('missions.randomToday'),
          missions: randomMissions,
          useNeonCards: true,
        ),
        _MissionSection(
          title: context.l10n.t('missions.tiles4x4'),
          missions: fixed4x4,
          useNeonCards: true,
        ),
        _MissionSection(
          title: context.l10n.t('missions.tiles5x5'),
          missions: fixed5x5,
          useNeonCards: true,
        ),
      ],
    );
  }
}

class _MissionSection extends StatelessWidget {
  final String title;
  final Iterable<Mission> missions;
  final bool useNeonCards;

  const _MissionSection({
    required this.title,
    required this.missions,
    this.useNeonCards = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
          child: Text(
            title,
            style: const TextStyle(
              color: _neonCyan,
              fontSize: 14,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
            ),
          ),
        ),
        for (final entry in missions.indexed) ...[
          _MissionCard(
            mission: entry.$2,
            useNeonStyle: useNeonCards,
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _MissionList extends StatelessWidget {
  final List<Mission> missions;
  final bool useNeonCards;

  const _MissionList({
    required this.missions,
    this.useNeonCards = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: _missionListPadding(context),
      itemCount: missions.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        return _MissionCard(
          mission: missions[index],
          useNeonStyle: useNeonCards,
        );
      },
    );
  }
}

class _MissionCard extends StatelessWidget {
  final Mission mission;
  final bool useNeonStyle;

  const _MissionCard({
    required this.mission,
    this.useNeonStyle = false,
  });

  bool get _useFramedMissionCard => false;
  bool get _isTilePointsMission =>
      mission.id == MissionIds.stagedTilePointsBoard4x4 ||
      mission.id == MissionIds.stagedTilePointsBoard5x5;
  bool get _isTestableHundredStageMission =>
      mission.categoryType != MissionCategoryType.daily &&
      (mission.taskType == MissionTaskType.wins ||
          mission.taskType == MissionTaskType.score ||
          mission.taskType == MissionTaskType.tiles) &&
      mission.totalStages == 100;
  bool get _isRewardMilestone => mission.activeBonusReward > 0;

  void _claimReward(BuildContext context) {
    final claimedReward =
        context.read<MissionManager>().claimReward(context, mission.id);
    if (claimedReward == null || !context.mounted) return;

    unawaited(SoundEffects.playCollect());
    showCoinRewardFeedback(context, claimedReward);
  }

  String _dailyDifficultyLabel(
    BuildContext context,
    DailyMissionDifficulty? difficulty,
  ) {
    return switch (difficulty) {
      DailyMissionDifficulty.easy => context.l10n.t('daily.easy'),
      DailyMissionDifficulty.medium => context.l10n.t('daily.medium'),
      DailyMissionDifficulty.hard => context.l10n.t('daily.hard'),
      null => context.l10n.t('daily.daily'),
    };
  }

  void _showStageTestDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.t('common.stageTest')),
        content: SizedBox(
          width: double.maxFinite,
          height: 420,
          child: GridView.builder(
            itemCount: mission.totalStages,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 1.6,
            ),
            itemBuilder: (context, index) {
              final stage = index + 1;
              final isMilestone = mission.stageBonuses[index] > 0;
              return OutlinedButton(
                onPressed: withClickSound(() {
                  context
                      .read<MissionManager>()
                      .prepareMissionStageForTesting(mission.id, stage);
                  Navigator.of(dialogContext).pop();
                }),
                style: OutlinedButton.styleFrom(
                  backgroundColor: isMilestone ? Colors.amber.shade100 : null,
                  padding: EdgeInsets.zero,
                ),
                child: Text('$stage'),
              );
            },
          ),
        ),
      ),
    );
  }

  void _showTilePointsInfo(BuildContext context) {
    const tilePoints = [
      (128, 1),
      (256, 2),
      (512, 3),
      (1024, 5),
      (2048, 8),
      (4096, 15),
      (8192, 30),
    ];

    showDialog<void>(
      context: context,
      builder: (dialogContext) => _MissionNeonDialog(
        icon: Icons.auto_graph_rounded,
        title: context.l10n.t('missions.tilePoints'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final entry in tilePoints)
              Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.l10n.tilePointsRow(entry.$1, entry.$2),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      context.l10n.scorePoints(entry.$2),
                      style: const TextStyle(
                        color: _neonCyan,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: withClickSound(() => Navigator.of(dialogContext).pop()),
            style: _missionDialogButtonStyle(),
            child: Text(
              context.l10n.t('common.understand'),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  MissionColorStyle get _colorStyle {
    if (mission.categoryType == MissionCategoryType.daily) {
      if (mission.isFixedDaily) return MissionColors.dailyFixed;
      return switch (mission.dailyDifficulty) {
        DailyMissionDifficulty.easy => MissionColors.dailyEasy,
        DailyMissionDifficulty.medium => MissionColors.dailyMedium,
        DailyMissionDifficulty.hard => MissionColors.dailyHard,
        null => MissionColors.daily,
      };
    }

    if (mission.taskType == MissionTaskType.score) {
      return MissionColors.score;
    }

    if (mission.categoryType == MissionCategoryType.general) {
      return MissionColors.generalAction;
    }

    if (mission.categoryType == MissionCategoryType.board4x4) {
      return MissionColors.tile4x4;
    }

    if (mission.categoryType == MissionCategoryType.board5x5) {
      return MissionColors.tile5x5;
    }

    switch (mission.id) {
      case MissionIds.winTwoGames3x3:
      case MissionIds.stagedWins3x3:
      case MissionIds.winTwoGames3x3NoPower:
        return MissionColors.easy3x3;
      case MissionIds.winOneGame3x3Medium:
      case MissionIds.winOneGame3x3MediumNoPower:
        return MissionColors.medium3x3;
      case MissionIds.winOneGame3x3Hard:
      case MissionIds.winOneGame3x3HardNoPower:
        return MissionColors.hard3x3;
      default:
        return MissionColors.easy3x3;
    }
  }

  ThreeByThreeDifficulty get _mission3x3Difficulty {
    switch (mission.id) {
      case MissionIds.winOneGame3x3Medium:
      case MissionIds.winOneGame3x3MediumNoPower:
        return ThreeByThreeDifficulty.medium;
      case MissionIds.winOneGame3x3Hard:
      case MissionIds.winOneGame3x3HardNoPower:
        return ThreeByThreeDifficulty.hard;
      default:
        return ThreeByThreeDifficulty.easy;
    }
  }

  void _openGame(
    BuildContext context,
    int boardSize, {
    ThreeByThreeDifficulty difficulty = ThreeByThreeDifficulty.easy,
  }) {
    Navigator.of(context).pushNamed(
      '/game',
      arguments: {
        'boardSize': boardSize,
        'threeByThreeDifficulty': difficulty.storageKey,
      },
    );
  }

  void _handleMissionTap(BuildContext context) {
    switch (mission.categoryType) {
      case MissionCategoryType.daily:
        if (mission.id.contains('_4x4_') ||
            mission.dailyGroup == DailyMissionGroup.finalScore4x4) {
          _openGame(context, 4);
        } else if (mission.id.contains('_5x5_') ||
            mission.dailyGroup == DailyMissionGroup.finalScore5x5) {
          _openGame(context, 5);
        } else {
          _showBoardChoiceDialog(context);
        }
        break;
      case MissionCategoryType.general:
        _showBoardChoiceDialog(context);
        break;
      case MissionCategoryType.board3x3:
        _openGame(context, 3, difficulty: _mission3x3Difficulty);
        break;
      case MissionCategoryType.board4x4:
        _openGame(context, 4);
        break;
      case MissionCategoryType.board5x5:
        _openGame(context, 5);
        break;
    }
  }

  void _showBoardChoiceDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return _MissionNeonDialog(
          icon: Icons.grid_view_rounded,
          title: context.l10n.t('missions.chooseBoard'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BoardChoiceButton(
                icon: Icons.grid_3x3_outlined,
                label: '3x3',
                onTap: () {
                  Navigator.of(dialogContext).pop();
                  _show3x3DifficultyChoiceDialog(context);
                },
              ),
              const SizedBox(height: 10),
              _BoardChoiceButton(
                icon: Icons.grid_4x4_outlined,
                label: '4x4',
                onTap: () {
                  Navigator.of(dialogContext).pop();
                  _openGame(context, 4);
                },
              ),
              const SizedBox(height: 10),
              _BoardChoiceButton(
                icon: Icons.grid_on_outlined,
                label: '5x5',
                onTap: () {
                  Navigator.of(dialogContext).pop();
                  _openGame(context, 5);
                },
              ),
            ],
          ),
          actions: [
            OutlinedButton(
              onPressed:
                  withClickSound(() => Navigator.of(dialogContext).pop()),
              style: _missionDialogButtonStyle(primary: false),
              child: Text(
                context.l10n.t('common.cancel'),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        );
      },
    );
  }

  void _show3x3DifficultyChoiceDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return _MissionNeonDialog(
          icon: Icons.grid_3x3_outlined,
          title: context.l10n.t('board.choose3x3'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BoardChoiceButton(
                icon: Icons.bolt_outlined,
                label: context.l10n.t('board.easy'),
                onTap: () {
                  Navigator.of(dialogContext).pop();
                  _openGame(
                    context,
                    3,
                    difficulty: ThreeByThreeDifficulty.easy,
                  );
                },
              ),
              const SizedBox(height: 10),
              _BoardChoiceButton(
                icon: Icons.auto_awesome_outlined,
                label: context.l10n.t('board.standard'),
                onTap: () {
                  Navigator.of(dialogContext).pop();
                  _openGame(
                    context,
                    3,
                    difficulty: ThreeByThreeDifficulty.medium,
                  );
                },
              ),
              const SizedBox(height: 10),
              _BoardChoiceButton(
                icon: Icons.local_fire_department_outlined,
                label: context.l10n.t('board.hard'),
                onTap: () {
                  Navigator.of(dialogContext).pop();
                  _openGame(
                    context,
                    3,
                    difficulty: ThreeByThreeDifficulty.hard,
                  );
                },
              ),
            ],
          ),
          actions: [
            OutlinedButton(
              onPressed:
                  withClickSound(() => Navigator.of(dialogContext).pop()),
              style: _missionDialogButtonStyle(primary: false),
              child: Text(
                context.l10n.t('common.cancel'),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFramedMission(BuildContext context) {
    final theme = Theme.of(context);
    final canClaim = mission.isCompletedAndNotClaimed;
    final completedAndClaimed = mission.isCompleted && mission.isClaimed;
    final progressTarget = mission.activeRequiredProgress;
    final progressValue =
        progressTarget == 0 ? 0.0 : mission.currentProgress / progressTarget;
    final accentColor = _colorStyle.accent;
    final isGeneralScorePrototype =
        mission.id == MissionIds.stagedScoreAllBoards;

    return Card(
      color: Colors.transparent,
      elevation: canClaim ? 3 : 1,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: AspectRatio(
        aspectRatio: 2.40,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final imageScale = constraints.maxWidth / 384;
            final imageScaleY = constraints.maxHeight / 128;

            return Ink(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/ramka.png'),
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.high,
                ),
              ),
              child: InkWell(
                onTap: withClickSound(() => _handleMissionTap(context)),
                child: Stack(
                  children: [
                    Positioned(
                      left: 14 * imageScale,
                      top: 102 * imageScaleY,
                      width: 12 * imageScale,
                      height: 12 * imageScaleY,
                      child: const ColoredBox(color: Color(0xFFDADCE7)),
                    ),
                    Positioned(
                      right: 14 * imageScale,
                      top: 102 * imageScaleY,
                      width: 12 * imageScale,
                      height: 12 * imageScaleY,
                      child: const ColoredBox(color: Color(0xFFDADCE7)),
                    ),
                    Positioned(
                      top: 5 * imageScaleY,
                      left: 16 * imageScale,
                      right: 16 * imageScale,
                      height: 25 * imageScaleY,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              context.l10n
                                  .missionTitle(mission.id, mission.title),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          SizedBox(width: 8 * imageScale),
                          const CoinIcon(size: 18),
                          const SizedBox(width: 4),
                          Text(
                            '+${mission.activeBaseReward}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (mission.activeBonusReward > 0)
                            Text(
                              ' +${mission.activeBonusReward}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.orangeAccent,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Positioned(
                      top: 44 * imageScaleY,
                      left: 18 * imageScale,
                      right: 18 * imageScale,
                      bottom: 12 * imageScaleY,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (isGeneralScorePrototype) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      context.l10n.missionDescription(
                                          mission.id, mission.description),
                                      maxLines: 1,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: Colors.black87,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8 * imageScale),
                                Text(
                                  mission.isFullyCompleted
                                      ? context.l10n
                                          .t('missions.allStagesFinished')
                                      : context.l10n.stageLabel(
                                          mission.currentStageNumber,
                                          mission.totalStages),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: accentColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 4 * imageScaleY),
                          ],
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progressValue.clamp(0, 1),
                              minHeight: 8,
                              backgroundColor: Colors.grey.shade300,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                canClaim ? Colors.green.shade600 : accentColor,
                              ),
                            ),
                          ),
                          if (mission.isStaged && !isGeneralScorePrototype) ...[
                            SizedBox(height: 5 * imageScaleY),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                mission.isFullyCompleted
                                    ? context.l10n
                                        .t('missions.allStagesFinished')
                                    : context.l10n.stageLabel(
                                        mission.currentStageNumber,
                                        mission.totalStages),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: accentColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                          SizedBox(height: 7 * imageScaleY),
                          Row(
                            children: [
                              Text(
                                '${mission.currentProgress} / $progressTarget',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const Spacer(),
                              if (mission.isFullyCompleted ||
                                  completedAndClaimed)
                                Text(
                                  context.l10n.t('common.finished'),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.green.shade700,
                                    fontWeight: FontWeight.w700,
                                  ),
                                )
                              else if (canClaim)
                                ElevatedButton.icon(
                                  onPressed: () => _claimReward(context),
                                  style: ElevatedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    minimumSize: const Size(0, 32),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.card_giftcard_outlined,
                                    size: 18,
                                  ),
                                  label: Text(context.l10n.t('common.claim')),
                                )
                              else
                                Text(
                                  context.l10n.t('common.inProgress'),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.black,
                                    fontWeight: FontWeight.w600,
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
            );
          },
        ),
      ),
    );
  }

  Widget _buildNeonMissionCard(
    BuildContext context, {
    bool settingsFrame = false,
  }) {
    final theme = Theme.of(context);
    final canClaim = mission.isCompletedAndNotClaimed;
    final completedAndClaimed = mission.isCompleted && mission.isClaimed;
    final progressTarget = mission.activeRequiredProgress;
    final progressValue =
        progressTarget == 0 ? 0.0 : mission.currentProgress / progressTarget;
    final colorStyle = _colorStyle;
    final accentColor =
        canClaim ? Colors.greenAccent.shade400 : colorStyle.accent;
    final topLabel = mission.categoryType == MissionCategoryType.daily
        ? (mission.isFixedDaily
            ? context.l10n.t('daily.fixed')
            : _dailyDifficultyLabel(context, mission.dailyDifficulty))
        : context.l10n.missionTitle(mission.id, mission.title);

    return SizedBox(
      height: 218,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: settingsFrame ? _glassPanel : _glassTile,
          border: Border.all(
            color: settingsFrame
                ? _neonCyan.withValues(alpha: canClaim ? 0.40 : 0.20)
                : accentColor.withValues(alpha: canClaim ? 0.72 : 0.34),
            width: settingsFrame ? 1.0 : (canClaim ? 1.8 : 1.2),
          ),
          boxShadow: [
            BoxShadow(
              color: settingsFrame
                  ? _neonPurple.withValues(alpha: canClaim ? 0.16 : 0.10)
                  : accentColor.withValues(alpha: canClaim ? 0.24 : 0.14),
              blurRadius: settingsFrame ? 24 : (canClaim ? 28 : 20),
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: withClickSound(() => _handleMissionTap(context)),
            child: Stack(
              children: [
                if (!settingsFrame)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 5,
                      decoration: BoxDecoration(
                        color: accentColor,
                        borderRadius: const BorderRadius.horizontal(
                          left: Radius.circular(18),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: accentColor.withValues(alpha: 0.75),
                            blurRadius: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    settingsFrame ? 14 : 18,
                    14,
                    14,
                    14,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: accentColor.withValues(alpha: 0.34),
                                ),
                              ),
                              child: Text(
                                topLabel.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: accentColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _NeonRewardPill(
                            reward: mission.activeBaseReward,
                            bonus: mission.activeBonusReward,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 56,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                context.l10n.missionDescription(
                                  mission.id,
                                  mission.description,
                                ),
                                maxLines: 3,
                                overflow: TextOverflow.fade,
                                softWrap: true,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontSize: 15,
                                  height: 1.12,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            if (_isTilePointsMission) ...[
                              const SizedBox(width: 6),
                              IconButton(
                                onPressed: withClickSound(
                                  () => _showTilePointsInfo(context),
                                ),
                                icon: const Icon(
                                  Icons.help_outline,
                                  size: 18,
                                  color: _softText,
                                ),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints.tightFor(
                                  width: 26,
                                  height: 26,
                                ),
                                tooltip: context.l10n
                                    .t('missions.tilePointsTooltip'),
                              ),
                            ],
                            if (kDebugMode && _isTestableHundredStageMission)
                              IconButton(
                                onPressed: withClickSound(
                                  () => _showStageTestDialog(context),
                                ),
                                icon: const Icon(
                                  Icons.science_outlined,
                                  size: 18,
                                  color: _softText,
                                ),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints.tightFor(
                                  width: 26,
                                  height: 26,
                                ),
                                tooltip: context.l10n.t('common.setTestStage'),
                              ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      if (mission.isStaged)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: mission.isFullyCompleted
                                      ? context.l10n
                                          .t('missions.allStagesFinished')
                                      : context.l10n.stageLabel(
                                          mission.currentStageNumber,
                                          mission.totalStages,
                                        ),
                                ),
                                if (!mission.isFullyCompleted &&
                                    _isRewardMilestone)
                                  TextSpan(
                                    text: "  ${context.l10n.t('common.bonus')}",
                                    style: const TextStyle(
                                      color: Colors.orangeAccent,
                                    ),
                                  ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: progressValue.clamp(0, 1),
                          minHeight: 8,
                          backgroundColor: Colors.white.withValues(alpha: 0.10),
                          valueColor:
                              AlwaysStoppedAnimation<Color>(accentColor),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 40,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${mission.currentProgress} / $progressTarget',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _softText,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (mission.isFullyCompleted || completedAndClaimed)
                              Text(
                                context.l10n.t('common.finished'),
                                style: TextStyle(
                                  color: Colors.greenAccent.shade400,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                ),
                              )
                            else if (canClaim)
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(13),
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.greenAccent.shade400,
                                      _neonCyan,
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                ),
                                child: TextButton.icon(
                                  onPressed: () => _claimReward(context),
                                  icon: const Icon(
                                    Icons.card_giftcard_outlined,
                                    size: 16,
                                  ),
                                  label: Text(context.l10n.t('common.claim')),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.black87,
                                    visualDensity: VisualDensity.compact,
                                    minimumSize: const Size(0, 32),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    textStyle: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              )
                            else
                              Text(
                                context.l10n.t('common.inProgress'),
                                style: const TextStyle(
                                  color: _softText,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                          ],
                        ),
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

  Widget _buildLegacyMissionCard(BuildContext context) {
    final theme = Theme.of(context);
    final canClaim = mission.isCompletedAndNotClaimed;
    final completedAndClaimed = mission.isCompleted && mission.isClaimed;
    final progressTarget = mission.activeRequiredProgress;
    final progressValue =
        progressTarget == 0 ? 0.0 : mission.currentProgress / progressTarget;
    final colorStyle = _colorStyle;
    final showTitle = mission.id == MissionIds.stagedScoreAllBoards;
    final topLabel = mission.categoryType == MissionCategoryType.daily
        ? (mission.isFixedDaily
            ? context.l10n.t('daily.fixed')
            : _dailyDifficultyLabel(context, mission.dailyDifficulty))
        : (showTitle
            ? context.l10n.missionTitle(mission.id, mission.title)
            : null);

    return SizedBox(
      height: 180,
      child: Card(
        color: colorStyle.background,
        elevation: canClaim ? 3 : 1,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: canClaim ? Colors.green.shade600 : colorStyle.accent,
            width: 1.5,
          ),
        ),
        child: InkWell(
          onTap: withClickSound(() => _handleMissionTap(context)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 32,
                  child: Row(
                    children: [
                      Expanded(
                        child: topLabel != null
                            ? FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  topLabel,
                                  maxLines: 1,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: mission.categoryType ==
                                            MissionCategoryType.daily
                                        ? colorStyle.accent
                                        : null,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      const SizedBox(width: 8),
                      _RewardChip(
                        reward: mission.activeBaseReward,
                        bonus: mission.activeBonusReward,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 22,
                  width: double.infinity,
                  child: Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            context.l10n.missionDescription(
                                mission.id, mission.description),
                            maxLines: 1,
                            style: showTitle
                                ? theme.textTheme.bodyMedium?.copyWith(
                                    color: Colors.grey.shade700,
                                    fontWeight: FontWeight.w500,
                                  )
                                : theme.textTheme.bodyLarge?.copyWith(
                                    color: Colors.black87,
                                    fontWeight: FontWeight.w600,
                                  ),
                          ),
                        ),
                      ),
                      if (_isTilePointsMission) ...[
                        const SizedBox(width: 6),
                        IconButton(
                          onPressed: withClickSound(
                            () => _showTilePointsInfo(context),
                          ),
                          icon: const Icon(Icons.help_outline, size: 18),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 24,
                            height: 22,
                          ),
                          tooltip: context.l10n.t('missions.tilePointsTooltip'),
                        ),
                      ],
                      if (kDebugMode && _isTestableHundredStageMission) ...[
                        const SizedBox(width: 6),
                        IconButton(
                          onPressed: withClickSound(
                            () => _showStageTestDialog(context),
                          ),
                          icon: const Icon(Icons.science_outlined, size: 18),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 24,
                            height: 22,
                          ),
                          tooltip: context.l10n.t('common.setTestStage'),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 16,
                  child: mission.isStaged
                      ? Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: mission.isFullyCompleted
                                    ? context.l10n
                                        .t('missions.allStagesFinished')
                                    : context.l10n.stageLabel(
                                        mission.currentStageNumber,
                                        mission.totalStages),
                              ),
                              if (!mission.isFullyCompleted &&
                                  _isRewardMilestone)
                                TextSpan(
                                  text: "  ${context.l10n.t('common.bonus')}",
                                  style: TextStyle(
                                    color: Colors.deepOrange.shade700,
                                  ),
                                ),
                            ],
                          ),
                          maxLines: 1,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorStyle.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                const Spacer(),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progressValue.clamp(0, 1),
                    minHeight: 7,
                    backgroundColor: Colors.grey.shade300,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      canClaim ? Colors.green.shade600 : colorStyle.accent,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 32,
                  child: Row(
                    children: [
                      Text(
                        '${mission.currentProgress} / $progressTarget',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      if (mission.isFullyCompleted || completedAndClaimed)
                        Text(
                          context.l10n.t('common.finished'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.green.shade700,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      else if (canClaim)
                        ElevatedButton.icon(
                          onPressed: () => _claimReward(context),
                          style: ElevatedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            minimumSize: const Size(0, 32),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                          ),
                          icon: const Icon(
                            Icons.card_giftcard_outlined,
                            size: 18,
                          ),
                          label: Text(context.l10n.t('common.claim')),
                        )
                      else
                        Text(
                          context.l10n.t('common.inProgress'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.grey.shade800,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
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

  @override
  Widget build(BuildContext context) {
    if (useNeonStyle) {
      return _buildNeonMissionCard(
        context,
        settingsFrame: true,
      );
    }

    if (_useFramedMissionCard) {
      return _buildFramedMission(context);
    }

    return _buildLegacyMissionCard(context);
  }
}

class _NeonRewardPill extends StatelessWidget {
  final int reward;
  final int bonus;

  const _NeonRewardPill({required this.reward, this.bonus = 0});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CoinIcon(size: 18),
          const SizedBox(width: 5),
          Text(
            '+$reward',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          if (bonus > 0)
            Text(
              ' +$bonus',
              style: const TextStyle(
                color: Colors.orangeAccent,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
        ],
      ),
    );
  }
}

class _RewardChip extends StatelessWidget {
  final int reward;
  final int bonus;

  const _RewardChip({required this.reward, this.bonus = 0});

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: const CoinIcon(size: 18),
      label: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '+$reward'),
            if (bonus > 0)
              TextSpan(
                text: ' +$bonus',
                style: TextStyle(
                  color: Colors.deepOrange.shade700,
                  fontWeight: FontWeight.w800,
                ),
              ),
          ],
        ),
      ),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
