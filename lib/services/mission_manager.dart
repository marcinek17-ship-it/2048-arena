import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../localization/app_localizations.dart';
import '../notifiers/player_points_notifier.dart';
import '../widgets/game_feedback_toast.dart';

enum MissionCategoryType {
  daily,
  general,
  board3x3,
  board4x4,
  board5x5,
}

class MissionIds {
  static const String dailyCompleteOneRound = 'daily_complete_1_round_v1';
  static const String dailyCompleteTwoRounds = 'daily_complete_2_rounds_v1';
  static const String dailyWinOne3x3 = 'daily_win_1_3x3_v1';
  static const String dailyWinTwo3x3 = 'daily_win_2_3x3_v1';
  static const String dailyWinNoPower3x3 = 'daily_win_no_power_3x3_v1';
  static const String dailyScore100Board4x4 = 'daily_score_100_4x4_v1';
  static const String dailyScore250Board4x4 = 'daily_score_250_4x4_v1';
  static const String dailyReachTile64Board4x4 = 'daily_tile_64_4x4_v1';
  static const String dailyReachTile128Board4x4 = 'daily_tile_128_4x4_v1';
  static const String dailyUseOneBomb = 'daily_use_1_bomb_v1';
  static const String dailyUseOneUndo = 'daily_use_1_undo_v1';
  static const String dailyWatchOneAd = 'daily_watch_1_ad_v1';
  static const String dailyMergeFiveTiles = 'daily_merge_5_tiles_v1';
  static const String dailyPlay3x3 = 'daily_play_3x3_v1';
  static const String dailyPlay4x4 = 'daily_play_4x4_v1';
  static const String dailyPlay5x5 = 'daily_play_5x5_v1';
  static const String dailyScore250Board5x5 = 'daily_score_250_5x5_v1';
  static const String dailyScore500Board5x5 = 'daily_score_500_5x5_v1';
  static const String dailyReachTile256Board5x5 = 'daily_tile_256_5x5_v1';
  static const String dailyUsePowerBoard5x5 = 'daily_use_power_5x5_v1';
  static const String completedRounds = 'completed_rounds_any_board_v1';
  static const String stagedScoreAllBoards = 'staged_score_all_boards_v1';
  static const String watchOneAd = 'watch_one_ad_v1';
  static const String useOneBomb = 'use_one_bomb_v1';
  static const String useOneUndo = 'use_one_undo_v1';
  static const String stagedScoreBoard3x3 = 'staged_score_3x3_v1';
  static const String winTwoGames3x3 = 'win_two_games_3x3_v1';
  static const String stagedWins3x3 = 'staged_wins_3x3_v1';
  static const String winTwoGames3x3NoPower = 'win_two_games_3x3_no_power_v1';
  static const String winOneGame3x3Medium = 'win_one_game_3x3_medium_v1';
  static const String winOneGame3x3Hard = 'win_one_game_3x3_hard_v1';
  static const String winOneGame3x3MediumNoPower =
      'win_one_game_3x3_medium_no_power_v1';
  static const String winOneGame3x3HardNoPower =
      'win_one_game_3x3_hard_no_power_v1';
  static const String reachTile256Board4x4 = 'reach_tile_256_4x4_v1';
  static const String reachTile512Board4x4 = 'reach_tile_512_4x4_v1';
  static const String reachTile1024Board4x4 = 'reach_tile_1024_4x4_v1';
  static const String reachTile2048Board4x4 = 'reach_tile_2048_4x4_v1';
  static const String stagedScoreBoard4x4 = 'staged_score_4x4_v1';
  static const String stagedScoreBoard5x5 = 'staged_score_5x5_v1';
  static const String stagedTilePointsBoard4x4 = 'staged_tile_points_4x4_v1';
  static const String stagedTilePointsBoard5x5 = 'staged_tile_points_5x5_v1';
  static const String reachTile512Board5x5 = 'reach_tile_512_5x5_v1';
  static const String reachTile1024Board5x5 = 'reach_tile_1024_5x5_v1';
  static const String reachTile2048Board5x5 = 'reach_tile_2048_5x5_v1';
  static const String dailyTile256Board4x4 = 'daily_tile_256_4x4_v2';
  static const String dailyTile512Board4x4 = 'daily_tile_512_4x4_v2';
  static const String dailyTile1024Board4x4 = 'daily_tile_1024_4x4_v2';
  static const String dailyTile2048Board4x4 = 'daily_tile_2048_4x4_v2';
  static const String dailyTile256Board5x5 = 'daily_tile_256_5x5_v2';
  static const String dailyTile512Board5x5 = 'daily_tile_512_5x5_v2';
  static const String dailyTile1024Board5x5 = 'daily_tile_1024_5x5_v2';
  static const String dailyTile2048Board5x5 = 'daily_tile_2048_5x5_v2';
}

enum MissionTaskType {
  completedRounds,
  ads,
  powerUps,
  wins,
  score,
  tiles,
  merges,
}

enum DailyMissionDifficulty {
  easy('ŁATWA', 1),
  medium('ŚREDNIA', 2),
  hard('TRUDNA', 3);

  final String label;
  final int stageCount;

  const DailyMissionDifficulty(this.label, this.stageCount);
}

enum DailyMissionGroup {
  bombs,
  undos,
  ads,
  merges,
  finalScore4x4,
  finalScore5x5,
  totalScore,
}

class Mission {
  final String id;
  final String title;
  final String description;
  final int reward;
  int currentProgress;
  final int requiredProgress;
  final bool resettable;
  final MissionCategoryType categoryType;
  final MissionTaskType taskType;
  final List<int> stageRequirements;
  final List<int> stageRewards;
  final List<int> stageBonuses;
  final DailyMissionDifficulty? dailyDifficulty;
  final DailyMissionGroup? dailyGroup;
  final bool isFixedDaily;
  int currentStageIndex;
  bool isFullyCompleted;
  bool isClaimed;

  bool get isStaged => stageRequirements.isNotEmpty;
  int get totalStages => stageRequirements.length;
  int get currentStageNumber => currentStageIndex + 1;
  int get activeRequiredProgress {
    if (!isStaged) return requiredProgress;
    if (isFullyCompleted) return stageRequirements.last;
    return stageRequirements[currentStageIndex];
  }

  int get activeReward {
    if (!isStaged || stageRewards.isEmpty) return reward;
    final rewardIndex = currentStageIndex.clamp(0, stageRewards.length - 1);
    return stageRewards[rewardIndex];
  }

  int get activeBonusReward {
    if (!isStaged || stageBonuses.isEmpty) return 0;
    final bonusIndex = currentStageIndex.clamp(0, stageBonuses.length - 1);
    return stageBonuses[bonusIndex];
  }

  int get activeBaseReward => activeReward - activeBonusReward;

  bool get isCompleted =>
      !isFullyCompleted && currentProgress >= activeRequiredProgress;
  bool get isCompletedAndNotClaimed => isCompleted && !isClaimed;
  bool get canReceiveProgress =>
      !isFullyCompleted &&
      !isCompletedAndNotClaimed &&
      (resettable || !isClaimed);

  Mission({
    required this.id,
    required this.title,
    required this.description,
    required this.reward,
    required this.categoryType,
    required this.taskType,
    required this.requiredProgress,
    this.stageRequirements = const [],
    this.stageRewards = const [],
    this.stageBonuses = const [],
    this.dailyDifficulty,
    this.dailyGroup,
    this.isFixedDaily = false,
    this.currentStageIndex = 0,
    this.isFullyCompleted = false,
    this.currentProgress = 0,
    this.resettable = true,
    this.isClaimed = false,
  });

  void resetProgress() {
    if (!resettable) return;
    currentProgress = 0;
    isClaimed = false;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'currentProgress': currentProgress,
        'currentStageIndex': currentStageIndex,
        'isFullyCompleted': isFullyCompleted,
        'isClaimed': isClaimed,
      };

  factory Mission.fromJsonData(
    Map<String, dynamic> json,
    Mission templateMission,
  ) {
    final hasStages = templateMission.stageRequirements.isNotEmpty;
    final savedStageIndex = !hasStages
        ? 0
        : (json['currentStageIndex'] as int? ?? 0)
            .clamp(0, templateMission.stageRequirements.length - 1);
    final savedFullyCompleted = json['isFullyCompleted'] as bool? ?? false;
    final savedProgress = json['currentProgress'] as int? ?? 0;
    var restoredStageIndex = savedStageIndex;
    var restoredIsFullyCompleted = savedFullyCompleted;
    var restoredIsClaimed = json['isClaimed'] as bool? ?? false;

    if (hasStages && savedFullyCompleted) {
      final lastStageIndex = templateMission.stageRequirements.length - 1;
      if (savedStageIndex >= lastStageIndex) {
        restoredStageIndex = lastStageIndex;
      } else {
        restoredStageIndex = savedStageIndex + 1;
        restoredIsFullyCompleted = false;
        restoredIsClaimed = false;
      }
    }

    return Mission(
      id: templateMission.id,
      title: templateMission.title,
      description: templateMission.description,
      reward: templateMission.reward,
      categoryType: templateMission.categoryType,
      taskType: templateMission.taskType,
      requiredProgress: templateMission.requiredProgress,
      stageRequirements: templateMission.stageRequirements,
      stageRewards: templateMission.stageRewards,
      stageBonuses: templateMission.stageBonuses,
      dailyDifficulty: templateMission.dailyDifficulty,
      dailyGroup: templateMission.dailyGroup,
      isFixedDaily: templateMission.isFixedDaily,
      currentStageIndex: restoredStageIndex,
      isFullyCompleted: restoredIsFullyCompleted,
      resettable: templateMission.resettable,
      currentProgress: savedProgress,
      isClaimed: restoredIsClaimed,
    );
  }

  void moveToNextStageOrComplete() {
    if (!isStaged) {
      resetProgress();
      return;
    }

    if (currentStageIndex >= stageRequirements.length - 1) {
      isFullyCompleted = true;
      isClaimed = true;
      currentProgress = activeRequiredProgress;
      return;
    }

    currentStageIndex++;
    isClaimed = false;
  }
}

class MissionManager extends ChangeNotifier {
  static const String _missionsStorageKey = 'missions_progress_tabs_v1';
  static const String _dailySelectionStorageKey = 'daily_missions_selection_v2';
  static const int _dailyMissionCount = 15;
  static const List<int> _easyWinMilestoneBonuses3x3 = [100, 195, 245, 440];
  static const List<int> _easyNoPowerWinMilestoneBonuses3x3 = [
    120,
    245,
    305,
    550,
  ];
  static const List<int> _mediumWinMilestoneBonuses3x3 = [
    145,
    290,
    365,
    660,
  ];
  static const List<int> _mediumNoPowerWinMilestoneBonuses3x3 = [
    175,
    350,
    440,
    795,
  ];
  static const List<int> _hardWinMilestoneBonuses3x3 = [210, 420, 525, 945];
  static const List<int> _hardNoPowerWinMilestoneBonuses3x3 = [
    250,
    495,
    620,
    1115,
  ];
  static final List<int> _winStageRequirements3x3 =
      _buildWinStageRequirements3x3();
  static final List<int> _easyWinStageRewards3x3 = _buildWinStageRewards3x3(
    regularPool: 3920,
    milestoneBonuses: _easyWinMilestoneBonuses3x3,
  );
  static final List<int> _easyNoPowerWinStageRewards3x3 =
      _buildWinStageRewards3x3(
    regularPool: 4880,
    milestoneBonuses: _easyNoPowerWinMilestoneBonuses3x3,
  );
  static final List<int> _mediumWinStageRewards3x3 = _buildWinStageRewards3x3(
    regularPool: 5840,
    milestoneBonuses: _mediumWinMilestoneBonuses3x3,
  );
  static final List<int> _mediumNoPowerWinStageRewards3x3 =
      _buildWinStageRewards3x3(
    regularPool: 7040,
    milestoneBonuses: _mediumNoPowerWinMilestoneBonuses3x3,
  );
  static final List<int> _hardWinStageRewards3x3 = _buildWinStageRewards3x3(
    regularPool: 8400,
    milestoneBonuses: _hardWinMilestoneBonuses3x3,
  );
  static final List<int> _hardNoPowerWinStageRewards3x3 =
      _buildWinStageRewards3x3(
    regularPool: 9920,
    milestoneBonuses: _hardNoPowerWinMilestoneBonuses3x3,
  );
  static final List<int> _easyWinStageBonuses3x3 =
      _buildWinStageBonuses3x3(_easyWinMilestoneBonuses3x3);
  static final List<int> _easyNoPowerWinStageBonuses3x3 =
      _buildWinStageBonuses3x3(_easyNoPowerWinMilestoneBonuses3x3);
  static final List<int> _mediumWinStageBonuses3x3 =
      _buildWinStageBonuses3x3(_mediumWinMilestoneBonuses3x3);
  static final List<int> _mediumNoPowerWinStageBonuses3x3 =
      _buildWinStageBonuses3x3(_mediumNoPowerWinMilestoneBonuses3x3);
  static final List<int> _hardWinStageBonuses3x3 =
      _buildWinStageBonuses3x3(_hardWinMilestoneBonuses3x3);
  static final List<int> _hardNoPowerWinStageBonuses3x3 =
      _buildWinStageBonuses3x3(_hardNoPowerWinMilestoneBonuses3x3);
  static final List<int> _scoreStageRequirements =
      _buildScoreStageRequirements();
  static final List<int> _scoreStageBonuses3x3 = _buildStageBonuses({
    10: 150,
    20: 200,
    30: 250,
    40: 300,
    50: 400,
    60: 500,
    70: 600,
    80: 700,
    90: 850,
    100: 1050,
  });
  static final List<int> _scoreStageBonuses4x4 = _buildStageBonuses({
    20: 400,
    40: 600,
    60: 900,
    80: 1200,
    100: 1900,
  });
  static final List<int> _scoreStageBonuses5x5 = _buildStageBonuses({
    20: 250,
    40: 400,
    60: 600,
    80: 850,
    100: 1400,
  });
  static final List<int> _scoreStageRewards3x3 = _buildStageRewards(
    requirements: _scoreStageRequirements,
    regularPool: 25000,
    stageBonuses: _scoreStageBonuses3x3,
  );
  static final List<int> _scoreStageRewards4x4 = _buildStageRewards(
    requirements: _scoreStageRequirements,
    regularPool: 12000,
    stageBonuses: _scoreStageBonuses4x4,
  );
  static final List<int> _scoreStageRewards5x5 = _buildStageRewards(
    requirements: _scoreStageRequirements,
    regularPool: 9000,
    stageBonuses: _scoreStageBonuses5x5,
  );
  static final List<int> _tileStageRequirements4x4 =
      _buildTileStageRequirements(initialIncrement: 25, totalTarget: 25000);
  static final List<int> _tileStageRequirements5x5 =
      _buildTileStageRequirements(initialIncrement: 50, totalTarget: 40000);
  static final List<int> _tileStageBonuses4x4 = _buildStageBonuses({
    20: 300,
    40: 500,
    60: 700,
    80: 1000,
    100: 1500,
  });
  static final List<int> _tileStageBonuses5x5 = _buildStageBonuses({
    20: 200,
    40: 300,
    60: 450,
    80: 600,
    100: 950,
  });
  static final List<int> _tileStageRewards4x4 = _buildStageRewards(
    requirements: _tileStageRequirements4x4,
    regularPool: 8000,
    stageBonuses: _tileStageBonuses4x4,
  );
  static final List<int> _tileStageRewards5x5 = _buildStageRewards(
    requirements: _tileStageRequirements5x5,
    regularPool: 6000,
    stageBonuses: _tileStageBonuses5x5,
  );

  static List<int> _buildWinStageRequirements3x3() {
    final requirements = <int>[1, 3, 6, 10, 15];
    var exactIncrement = 5.0;

    for (var stage = 6; stage <= 100; stage++) {
      final multiplier = switch (stage) {
        <= 10 => 1.12,
        <= 20 => 1.055,
        <= 40 => 1.023,
        <= 70 => 1.011,
        _ => 1.005,
      };
      exactIncrement *= multiplier;
      requirements.add(requirements.last + exactIncrement.round());
    }

    return List<int>.unmodifiable(requirements);
  }

  static List<int> _buildScoreStageRequirements() {
    final requirements = <int>[];
    for (var stage = 1; stage <= 100; stage++) {
      final rawTarget = 5000 * stage + (5000 / 99) * stage * (stage - 1);
      requirements.add((rawTarget / 100).round() * 100);
    }
    requirements[99] = 1000000;
    return List<int>.unmodifiable(requirements);
  }

  static List<int> _buildTileStageRequirements({
    required int initialIncrement,
    required int totalTarget,
  }) {
    final finalIncrement = totalTarget * 2 / 100 - initialIncrement;
    final incrementGrowth = (finalIncrement - initialIncrement) / 99;
    final requirements = <int>[];
    for (var stage = 1; stage <= 100; stage++) {
      final rawTarget =
          stage / 2 * (2 * initialIncrement + (stage - 1) * incrementGrowth);
      requirements.add(rawTarget.round());
    }
    requirements[99] = totalTarget;
    return List<int>.unmodifiable(requirements);
  }

  static List<int> _buildStageBonuses(Map<int, int> bonusesByStage) {
    final bonuses = List<int>.filled(100, 0);
    for (final entry in bonusesByStage.entries) {
      bonuses[entry.key - 1] = entry.value;
    }
    return List<int>.unmodifiable(bonuses);
  }

  static List<int> _buildStageRewards({
    required List<int> requirements,
    required int regularPool,
    required List<int> stageBonuses,
  }) {
    assert(regularPool % 5 == 0);
    assert(stageBonuses.length == 100);

    final rawRewards = <double>[];
    final rewardUnits = <int>[];
    final totalProgress = requirements.last;

    for (var index = 0; index < requirements.length; index++) {
      final previousTarget = index == 0 ? 0 : requirements[index - 1];
      final progressForStage = requirements[index] - previousTarget;
      final rawReward = regularPool * 0.20 / 100 +
          regularPool * 0.80 * progressForStage / totalProgress;
      rawRewards.add(rawReward);
      rewardUnits.add((rawReward / 5).floor());
    }

    final unitsLeft =
        regularPool ~/ 5 - rewardUnits.fold(0, (sum, value) => sum + value);
    final remainderOrder = List<int>.generate(100, (index) => index)
      ..sort((first, second) {
        final firstRemainder =
            rawRewards[first] / 5 - (rawRewards[first] / 5).floor();
        final secondRemainder =
            rawRewards[second] / 5 - (rawRewards[second] / 5).floor();
        final remainderComparison = secondRemainder.compareTo(firstRemainder);
        return remainderComparison != 0
            ? remainderComparison
            : first.compareTo(second);
      });

    for (var index = 0; index < unitsLeft; index++) {
      rewardUnits[remainderOrder[index]]++;
    }

    return List<int>.unmodifiable([
      for (var index = 0; index < rewardUnits.length; index++)
        rewardUnits[index] * 5 + stageBonuses[index],
    ]);
  }

  static List<int> _buildWinStageRewards3x3({
    required int regularPool,
    required List<int> milestoneBonuses,
  }) {
    assert(regularPool % 5 == 0);
    assert(milestoneBonuses.length == 4);

    final rawRewards = <double>[];
    final rewardUnits = <int>[];
    final totalWins = _winStageRequirements3x3.last;

    for (var index = 0; index < _winStageRequirements3x3.length; index++) {
      final previousTarget =
          index == 0 ? 0 : _winStageRequirements3x3[index - 1];
      final winsForStage = _winStageRequirements3x3[index] - previousTarget;
      final rawReward = regularPool * 0.20 / 100 +
          regularPool * 0.80 * winsForStage / totalWins;
      rawRewards.add(rawReward);
      rewardUnits.add((rawReward / 5).floor());
    }

    final unitsLeft =
        regularPool ~/ 5 - rewardUnits.fold(0, (sum, value) => sum + value);
    final remainderOrder = List<int>.generate(100, (index) => index)
      ..sort((first, second) {
        final firstRemainder =
            rawRewards[first] / 5 - (rawRewards[first] / 5).floor();
        final secondRemainder =
            rawRewards[second] / 5 - (rawRewards[second] / 5).floor();
        final remainderComparison = secondRemainder.compareTo(firstRemainder);
        return remainderComparison != 0
            ? remainderComparison
            : first.compareTo(second);
      });

    for (var index = 0; index < unitsLeft; index++) {
      rewardUnits[remainderOrder[index]]++;
    }

    final rewards = rewardUnits.map((units) => units * 5).toList();
    const milestoneIndexes = [24, 49, 74, 99];
    for (var index = 0; index < milestoneIndexes.length; index++) {
      rewards[milestoneIndexes[index]] += milestoneBonuses[index];
    }

    return List<int>.unmodifiable(rewards);
  }

  static List<int> _buildWinStageBonuses3x3(List<int> milestoneBonuses) {
    final bonuses = List<int>.filled(100, 0);
    const milestoneIndexes = [24, 49, 74, 99];
    for (var index = 0; index < milestoneIndexes.length; index++) {
      bonuses[milestoneIndexes[index]] = milestoneBonuses[index];
    }
    return List<int>.unmodifiable(bonuses);
  }

  Map<MissionCategoryType, List<Mission>> _categorizedMissions = {};
  late List<Mission> _dailyMissionPool;
  late List<Mission> _fixedDailyMissions;
  late Map<DailyMissionGroup, Map<DailyMissionDifficulty, Mission>>
      _dailyMissionGroups;
  late final Future<void> initialized;
  String? _lastVerifiedDailyDate;

  MissionManager() {
    _initializeMissionDefinitions();
    initialized = _loadMissionsProgress();
  }

  List<Mission> get allMissions {
    return [
      for (final missionList in _categorizedMissions.values) ...missionList,
    ];
  }

  List<Mission> getMissionsForCategory(MissionCategoryType categoryType) {
    return _categorizedMissions[categoryType] ?? [];
  }

  String get _todayKey {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  void _initializeMissionDefinitions() {
    _fixedDailyMissions = _buildFixedDailyMissions();
    _dailyMissionGroups = _buildDailyMissionGroups();
    _dailyMissionPool = [
      ..._fixedDailyMissions,
      for (final variants in _dailyMissionGroups.values) ...variants.values,
      ..._buildDailyMissionPool(),
    ];
    _categorizedMissions = {
      MissionCategoryType.daily: [],
      MissionCategoryType.general: [
        Mission(
          id: MissionIds.stagedScoreAllBoards,
          title: 'SUMA PUNKTÓW',
          description: 'Punkty zebrane ze wszystkich plansz.',
          reward: 10,
          categoryType: MissionCategoryType.general,
          taskType: MissionTaskType.score,
          requiredProgress: 1,
          stageRequirements: [1000, 5000, 15000, 35000, 65000],
        ),
        Mission(
          id: MissionIds.watchOneAd,
          title: 'Obejrzyj reklamę',
          description: 'Obejrzyj 3 reklamy.',
          reward: 20,
          categoryType: MissionCategoryType.general,
          taskType: MissionTaskType.ads,
          requiredProgress: 3,
        ),
        Mission(
          id: MissionIds.useOneBomb,
          title: 'Użyj bomby',
          description: 'Użyj 3 bomb.',
          reward: 20,
          categoryType: MissionCategoryType.general,
          taskType: MissionTaskType.powerUps,
          requiredProgress: 3,
        ),
        Mission(
          id: MissionIds.useOneUndo,
          title: 'Użyj cofnięcia',
          description: 'Użyj 3 cofnięć.',
          reward: 20,
          categoryType: MissionCategoryType.general,
          taskType: MissionTaskType.powerUps,
          requiredProgress: 3,
        ),
      ],
      MissionCategoryType.board3x3: [
        Mission(
          id: MissionIds.stagedScoreBoard3x3,
          title: 'Etapy punktów 3x3',
          description: 'Zbieraj punkty na planszach 3x3.',
          reward: 10,
          categoryType: MissionCategoryType.board3x3,
          taskType: MissionTaskType.score,
          requiredProgress: 1,
          stageRequirements: _scoreStageRequirements,
          stageRewards: _scoreStageRewards3x3,
          stageBonuses: _scoreStageBonuses3x3,
        ),
        Mission(
          id: MissionIds.stagedWins3x3,
          title: 'Etapy zwycięstw 3x3 Easy',
          description: 'Wygrywaj na planszy 3x3 Easy.',
          reward: 10,
          categoryType: MissionCategoryType.board3x3,
          taskType: MissionTaskType.wins,
          requiredProgress: 1,
          stageRequirements: _winStageRequirements3x3,
          stageRewards: _easyWinStageRewards3x3,
          stageBonuses: _easyWinStageBonuses3x3,
        ),
        Mission(
          id: MissionIds.winTwoGames3x3NoPower,
          title: 'Etapy bez power-upa 3x3 Easy',
          description: 'Wygrywaj na planszy 3x3 Easy bez power-upów.',
          reward: 10,
          categoryType: MissionCategoryType.board3x3,
          taskType: MissionTaskType.wins,
          requiredProgress: 1,
          stageRequirements: _winStageRequirements3x3,
          stageRewards: _easyNoPowerWinStageRewards3x3,
          stageBonuses: _easyNoPowerWinStageBonuses3x3,
        ),
        Mission(
          id: MissionIds.winOneGame3x3Medium,
          title: 'Etapy zwycięstw 3x3 Medium',
          description: 'Wygrywaj na planszy 3x3 Medium.',
          reward: 15,
          categoryType: MissionCategoryType.board3x3,
          taskType: MissionTaskType.wins,
          requiredProgress: 1,
          stageRequirements: _winStageRequirements3x3,
          stageRewards: _mediumWinStageRewards3x3,
          stageBonuses: _mediumWinStageBonuses3x3,
        ),
        Mission(
          id: MissionIds.winOneGame3x3MediumNoPower,
          title: 'Etapy bez power-upa 3x3 Medium',
          description: 'Wygrywaj na planszy 3x3 Medium bez power-upów.',
          reward: 15,
          categoryType: MissionCategoryType.board3x3,
          taskType: MissionTaskType.wins,
          requiredProgress: 1,
          stageRequirements: _winStageRequirements3x3,
          stageRewards: _mediumNoPowerWinStageRewards3x3,
          stageBonuses: _mediumNoPowerWinStageBonuses3x3,
        ),
        Mission(
          id: MissionIds.winOneGame3x3Hard,
          title: 'Etapy zwycięstw 3x3 Hard',
          description: 'Wygrywaj na planszy 3x3 Hard.',
          reward: 25,
          categoryType: MissionCategoryType.board3x3,
          taskType: MissionTaskType.wins,
          requiredProgress: 1,
          stageRequirements: _winStageRequirements3x3,
          stageRewards: _hardWinStageRewards3x3,
          stageBonuses: _hardWinStageBonuses3x3,
        ),
        Mission(
          id: MissionIds.winOneGame3x3HardNoPower,
          title: 'Etapy bez power-upa 3x3 Hard',
          description: 'Wygrywaj na planszy 3x3 Hard bez power-upów.',
          reward: 25,
          categoryType: MissionCategoryType.board3x3,
          taskType: MissionTaskType.wins,
          requiredProgress: 1,
          stageRequirements: _winStageRequirements3x3,
          stageRewards: _hardNoPowerWinStageRewards3x3,
          stageBonuses: _hardNoPowerWinStageBonuses3x3,
        ),
      ],
      MissionCategoryType.board4x4: [
        Mission(
          id: MissionIds.stagedScoreBoard4x4,
          title: 'Etapy punktów 4x4',
          description: 'Zbieraj punkty na planszy 4x4.',
          reward: 15,
          categoryType: MissionCategoryType.board4x4,
          taskType: MissionTaskType.score,
          requiredProgress: 1,
          stageRequirements: _scoreStageRequirements,
          stageRewards: _scoreStageRewards4x4,
          stageBonuses: _scoreStageBonuses4x4,
        ),
        Mission(
          id: MissionIds.reachTile256Board4x4,
          title: 'Kafelek 256',
          description: 'Stwórz kafelek 256 na planszy 4x4.',
          reward: 10,
          categoryType: MissionCategoryType.board4x4,
          taskType: MissionTaskType.tiles,
          requiredProgress: 1,
        ),
        Mission(
          id: MissionIds.reachTile512Board4x4,
          title: 'Kafelek 512',
          description: 'Stwórz kafelek 512 na planszy 4x4.',
          reward: 15,
          categoryType: MissionCategoryType.board4x4,
          taskType: MissionTaskType.tiles,
          requiredProgress: 1,
        ),
        Mission(
          id: MissionIds.reachTile1024Board4x4,
          title: 'Kafelek 1024',
          description: 'Stwórz kafelek 1024 na planszy 4x4.',
          reward: 20,
          categoryType: MissionCategoryType.board4x4,
          taskType: MissionTaskType.tiles,
          requiredProgress: 1,
        ),
        Mission(
          id: MissionIds.reachTile2048Board4x4,
          title: 'Kafelek 2048',
          description: 'Stwórz kafelek 2048 na planszy 4x4.',
          reward: 30,
          categoryType: MissionCategoryType.board4x4,
          taskType: MissionTaskType.tiles,
          requiredProgress: 1,
        ),
      ],
      MissionCategoryType.board5x5: [
        Mission(
          id: MissionIds.stagedScoreBoard5x5,
          title: 'Etapy punktów 5x5',
          description: 'Zbieraj punkty na planszy 5x5.',
          reward: 20,
          categoryType: MissionCategoryType.board5x5,
          taskType: MissionTaskType.score,
          requiredProgress: 1,
          stageRequirements: _scoreStageRequirements,
          stageRewards: _scoreStageRewards5x5,
          stageBonuses: _scoreStageBonuses5x5,
        ),
        Mission(
          id: MissionIds.reachTile512Board5x5,
          title: 'Kafelek 512',
          description: 'Stwórz kafelek 512 na planszy 5x5.',
          reward: 15,
          categoryType: MissionCategoryType.board5x5,
          taskType: MissionTaskType.tiles,
          requiredProgress: 1,
        ),
        Mission(
          id: MissionIds.reachTile1024Board5x5,
          title: 'Kafelek 1024',
          description: 'Stwórz kafelek 1024 na planszy 5x5.',
          reward: 20,
          categoryType: MissionCategoryType.board5x5,
          taskType: MissionTaskType.tiles,
          requiredProgress: 1,
        ),
        Mission(
          id: MissionIds.reachTile2048Board5x5,
          title: 'Kafelek 2048',
          description: 'Stwórz kafelek 2048 na planszy 5x5.',
          reward: 30,
          categoryType: MissionCategoryType.board5x5,
          taskType: MissionTaskType.tiles,
          requiredProgress: 1,
        ),
      ],
    };
    _categorizedMissions[MissionCategoryType.general] = [];
    _categorizedMissions[MissionCategoryType.board4x4] =
        _categorizedMissions[MissionCategoryType.board4x4]!
            .where((mission) => mission.id == MissionIds.stagedScoreBoard4x4)
            .toList()
          ..add(
            Mission(
              id: MissionIds.stagedTilePointsBoard4x4,
              title: 'Punkty kafelkowe 4x4',
              description: 'Zdobywaj punkty kafelkowe na planszy 4x4.',
              reward: 10,
              categoryType: MissionCategoryType.board4x4,
              taskType: MissionTaskType.tiles,
              requiredProgress: 25,
              stageRequirements: _tileStageRequirements4x4,
              stageRewards: _tileStageRewards4x4,
              stageBonuses: _tileStageBonuses4x4,
            ),
          );
    _categorizedMissions[MissionCategoryType.board5x5] =
        _categorizedMissions[MissionCategoryType.board5x5]!
            .where((mission) => mission.id == MissionIds.stagedScoreBoard5x5)
            .toList()
          ..add(
            Mission(
              id: MissionIds.stagedTilePointsBoard5x5,
              title: 'Punkty kafelkowe 5x5',
              description: 'Zdobywaj punkty kafelkowe na planszy 5x5.',
              reward: 10,
              categoryType: MissionCategoryType.board5x5,
              taskType: MissionTaskType.tiles,
              requiredProgress: 50,
              stageRequirements: _tileStageRequirements5x5,
              stageRewards: _tileStageRewards5x5,
              stageBonuses: _tileStageBonuses5x5,
            ),
          );
  }

  Mission _buildDailyVariant({
    required DailyMissionGroup group,
    required DailyMissionDifficulty difficulty,
    required String description,
    required MissionTaskType taskType,
    required List<int> requirements,
    required List<int> rewards,
  }) {
    final stageCount = difficulty.stageCount;
    final selectedRequirements = requirements.take(stageCount).toList();
    final selectedRewards = rewards.take(stageCount).toList();

    return Mission(
      id: 'daily_${group.name}_${difficulty.name}_v2',
      title: difficulty.label,
      description: description,
      reward: selectedRewards.first,
      categoryType: MissionCategoryType.daily,
      taskType: taskType,
      requiredProgress: selectedRequirements.first,
      stageRequirements: selectedRequirements,
      stageRewards: selectedRewards,
      dailyDifficulty: difficulty,
      dailyGroup: group,
      resettable: false,
    );
  }

  Map<DailyMissionGroup, Map<DailyMissionDifficulty, Mission>>
      _buildDailyMissionGroups() {
    Map<DailyMissionDifficulty, Mission> variants({
      required DailyMissionGroup group,
      required String description,
      required MissionTaskType taskType,
      required List<int> requirements,
      required List<int> rewards,
    }) {
      return {
        for (final difficulty in DailyMissionDifficulty.values)
          difficulty: _buildDailyVariant(
            group: group,
            difficulty: difficulty,
            description: description,
            taskType: taskType,
            requirements: requirements,
            rewards: rewards,
          ),
      };
    }

    return {
      DailyMissionGroup.bombs: variants(
        group: DailyMissionGroup.bombs,
        description: 'Używaj bomb z ekwipunku.',
        taskType: MissionTaskType.powerUps,
        requirements: const [3, 5, 10],
        rewards: const [60, 50, 100],
      ),
      DailyMissionGroup.undos: variants(
        group: DailyMissionGroup.undos,
        description: 'Używaj cofnięć z ekwipunku.',
        taskType: MissionTaskType.powerUps,
        requirements: const [3, 5, 10],
        rewards: const [45, 35, 70],
      ),
      DailyMissionGroup.ads: variants(
        group: DailyMissionGroup.ads,
        description: 'Oglądaj reklamy.',
        taskType: MissionTaskType.ads,
        requirements: const [5, 7, 10],
        rewards: const [35, 25, 40],
      ),
      DailyMissionGroup.merges: variants(
        group: DailyMissionGroup.merges,
        description: 'Łącz kafelki na dowolnej planszy.',
        taskType: MissionTaskType.merges,
        requirements: const [500, 1000, 2000],
        rewards: const [20, 15, 25],
      ),
      DailyMissionGroup.finalScore4x4: variants(
        group: DailyMissionGroup.finalScore4x4,
        description: 'Kończ gry na planszy 4x4.',
        taskType: MissionTaskType.score,
        requirements: const [10000, 12500, 15000],
        rewards: const [30, 25, 45],
      ),
      DailyMissionGroup.finalScore5x5: variants(
        group: DailyMissionGroup.finalScore5x5,
        description: 'Kończ gry na planszy 5x5.',
        taskType: MissionTaskType.score,
        requirements: const [20000, 25000, 30000],
        rewards: const [30, 25, 45],
      ),
      DailyMissionGroup.totalScore: variants(
        group: DailyMissionGroup.totalScore,
        description: 'Zbieraj punkty na wszystkich planszach.',
        taskType: MissionTaskType.score,
        requirements: const [20000, 35000, 50000],
        rewards: const [50, 50, 50],
      ),
    };
  }

  List<Mission> _buildFixedDailyMissions() {
    Mission tileMission({
      required String id,
      required int boardSize,
      required int tileValue,
      required int count,
      required int reward,
    }) {
      return Mission(
        id: id,
        title: 'STAŁA',
        description:
            'Stwórz kafelek $tileValue ${count == 1 ? 'raz' : '$count razy'} na $boardSize x $boardSize.',
        reward: reward,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.tiles,
        requiredProgress: count,
        resettable: false,
        isFixedDaily: true,
      );
    }

    return [
      tileMission(
        id: MissionIds.dailyTile256Board4x4,
        boardSize: 4,
        tileValue: 256,
        count: 5,
        reward: 40,
      ),
      tileMission(
        id: MissionIds.dailyTile512Board4x4,
        boardSize: 4,
        tileValue: 512,
        count: 5,
        reward: 60,
      ),
      tileMission(
        id: MissionIds.dailyTile1024Board4x4,
        boardSize: 4,
        tileValue: 1024,
        count: 3,
        reward: 80,
      ),
      tileMission(
        id: MissionIds.dailyTile2048Board4x4,
        boardSize: 4,
        tileValue: 2048,
        count: 1,
        reward: 100,
      ),
      tileMission(
        id: MissionIds.dailyTile256Board5x5,
        boardSize: 5,
        tileValue: 256,
        count: 5,
        reward: 30,
      ),
      tileMission(
        id: MissionIds.dailyTile512Board5x5,
        boardSize: 5,
        tileValue: 512,
        count: 5,
        reward: 50,
      ),
      tileMission(
        id: MissionIds.dailyTile1024Board5x5,
        boardSize: 5,
        tileValue: 1024,
        count: 3,
        reward: 70,
      ),
      tileMission(
        id: MissionIds.dailyTile2048Board5x5,
        boardSize: 5,
        tileValue: 2048,
        count: 1,
        reward: 90,
      ),
    ];
  }

  List<Mission> _buildDailyMissionPool() {
    return [
      Mission(
        id: MissionIds.dailyCompleteOneRound,
        title: 'Zakończ 1 rundę',
        description: 'Zakończ 1 rundę na dowolnej planszy.',
        reward: 10,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.completedRounds,
        requiredProgress: 1,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyCompleteTwoRounds,
        title: 'Zakończ 2 rundy',
        description: 'Zakończ 2 rundy na dowolnej planszy.',
        reward: 15,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.completedRounds,
        requiredProgress: 2,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyWinOne3x3,
        title: 'Wygraj 1 raz na 3x3',
        description: 'Wygraj 1 rundę na planszy 3x3.',
        reward: 10,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.wins,
        requiredProgress: 1,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyWinTwo3x3,
        title: 'Wygraj 2 razy na 3x3',
        description: 'Wygraj 2 rundy na planszy 3x3.',
        reward: 15,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.wins,
        requiredProgress: 2,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyWinNoPower3x3,
        title: 'Wygraj bez power-upa',
        description: 'Wygraj 1 rundę 3x3 bez bomby i cofnięcia.',
        reward: 20,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.wins,
        requiredProgress: 1,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyScore100Board4x4,
        title: '100 punktów na 4x4',
        description: 'Osiągnij 100 punktów na planszy 4x4.',
        reward: 10,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.score,
        requiredProgress: 100,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyScore250Board4x4,
        title: '250 punktów na 4x4',
        description: 'Osiągnij 250 punktów na planszy 4x4.',
        reward: 15,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.score,
        requiredProgress: 250,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyReachTile64Board4x4,
        title: 'Kafelek 64 na 4x4',
        description: 'Stwórz kafelek 64 na planszy 4x4.',
        reward: 10,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.tiles,
        requiredProgress: 1,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyReachTile128Board4x4,
        title: 'Kafelek 128 na 4x4',
        description: 'Stwórz kafelek 128 na planszy 4x4.',
        reward: 15,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.tiles,
        requiredProgress: 1,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyUseOneBomb,
        title: 'Użyj 1 bomby',
        description: 'Użyj 1 bomby na dowolnej planszy.',
        reward: 10,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.powerUps,
        requiredProgress: 1,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyUseOneUndo,
        title: 'Użyj 1 cofnięcia',
        description: 'Użyj 1 cofnięcia na dowolnej planszy.',
        reward: 10,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.powerUps,
        requiredProgress: 1,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyWatchOneAd,
        title: 'Obejrzyj 1 reklamę',
        description: 'Obejrzyj 1 reklamę w dowolnym miejscu gry.',
        reward: 10,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.ads,
        requiredProgress: 1,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyMergeFiveTiles,
        title: '5 połączeń kafelków',
        description: 'Wykonaj 5 połączeń kafelków na dowolnej planszy.',
        reward: 10,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.merges,
        requiredProgress: 5,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyPlay3x3,
        title: 'Zagraj na 3x3',
        description: 'Rozpocznij rundę na planszy 3x3.',
        reward: 10,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.completedRounds,
        requiredProgress: 1,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyPlay4x4,
        title: 'Zagraj na 4x4',
        description: 'Rozpocznij rundę na planszy 4x4.',
        reward: 10,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.completedRounds,
        requiredProgress: 1,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyPlay5x5,
        title: 'Zagraj na 5x5',
        description: 'Rozpocznij rundę na planszy 5x5.',
        reward: 10,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.completedRounds,
        requiredProgress: 1,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyScore250Board5x5,
        title: '250 punktów na 5x5',
        description: 'Osiągnij 250 punktów na planszy 5x5.',
        reward: 15,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.score,
        requiredProgress: 250,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyScore500Board5x5,
        title: '500 punktów na 5x5',
        description: 'Osiągnij 500 punktów na planszy 5x5.',
        reward: 20,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.score,
        requiredProgress: 500,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyReachTile256Board5x5,
        title: 'Kafelek 256 na 5x5',
        description: 'Stwórz kafelek 256 na planszy 5x5.',
        reward: 15,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.tiles,
        requiredProgress: 1,
        resettable: false,
      ),
      Mission(
        id: MissionIds.dailyUsePowerBoard5x5,
        title: 'Power-up na 5x5',
        description: 'Użyj bomby albo cofnięcia na planszy 5x5.',
        reward: 15,
        categoryType: MissionCategoryType.daily,
        taskType: MissionTaskType.powerUps,
        requiredProgress: 1,
        resettable: false,
      ),
    ];
  }

  Future<bool> _ensureDailyMissionsForToday(SharedPreferences prefs) async {
    final today = _todayKey;
    _lastVerifiedDailyDate = today;
    final savedSelectionJson = prefs.getString(_dailySelectionStorageKey);

    if (savedSelectionJson != null) {
      try {
        final data = json.decode(savedSelectionJson) as Map<String, dynamic>;
        final savedDate = data['date'] as String?;
        final savedIds =
            (data['ids'] as List<dynamic>?)?.cast<String>() ?? const [];

        if (savedDate == today && savedIds.length == _dailyMissionCount) {
          _categorizedMissions[MissionCategoryType.daily] =
              _missionsFromDailyIds(savedIds);
          return false;
        }
      } catch (error) {
        if (kDebugMode) {
          print('MissionManager: Błąd wyboru dziennych misji: $error');
        }
      }
    }

    await _rollDailyMissions(prefs, dateKey: today);
    return true;
  }

  Future<void> refreshDailyMissionsIfNeeded() async {
    if (_lastVerifiedDailyDate == _todayKey) return;

    final prefs = await SharedPreferences.getInstance();
    final rerolled = await _ensureDailyMissionsForToday(prefs);
    if (!rerolled) return;

    await _saveMissionsProgress();
    notifyListeners();
  }

  List<Mission> _missionsFromDailyIds(List<String> ids) {
    return ids
        .map((id) => _dailyMissionPool.where((mission) => mission.id == id))
        .where((matches) => matches.isNotEmpty)
        .map((matches) => matches.first)
        .map(_copyMissionTemplate)
        .toList();
  }

  Mission _copyMissionTemplate(Mission template) {
    return Mission(
      id: template.id,
      title: template.title,
      description: template.description,
      reward: template.reward,
      categoryType: template.categoryType,
      taskType: template.taskType,
      requiredProgress: template.requiredProgress,
      stageRequirements: template.stageRequirements,
      stageRewards: template.stageRewards,
      stageBonuses: template.stageBonuses,
      dailyDifficulty: template.dailyDifficulty,
      dailyGroup: template.dailyGroup,
      isFixedDaily: template.isFixedDaily,
      resettable: template.resettable,
    );
  }

  Future<void> _rollDailyMissions(
    SharedPreferences prefs, {
    required String dateKey,
  }) async {
    final random = Random();
    final groups = DailyMissionGroup.values.toList()..shuffle(random);
    final difficulties = <DailyMissionDifficulty>[
      DailyMissionDifficulty.easy,
      DailyMissionDifficulty.easy,
      DailyMissionDifficulty.medium,
      DailyMissionDifficulty.medium,
      DailyMissionDifficulty.medium,
      DailyMissionDifficulty.hard,
      DailyMissionDifficulty.hard,
    ]..shuffle(random);
    final selectedRandom = <Mission>[
      for (var index = 0; index < groups.length; index++)
        _dailyMissionGroups[groups[index]]![difficulties[index]]!,
    ];
    final selected = [...selectedRandom, ..._fixedDailyMissions];
    _categorizedMissions[MissionCategoryType.daily] =
        selected.map(_copyMissionTemplate).toList();

    await prefs.setString(
      _dailySelectionStorageKey,
      json.encode({
        'date': dateKey,
        'ids': selected.map((mission) => mission.id).toList(),
      }),
    );
  }

  Future<void> rerollDailyMissionsForTesting() async {
    final prefs = await SharedPreferences.getInstance();
    await _rollDailyMissions(prefs, dateKey: _todayKey);
    await _saveMissionsProgress();
    notifyListeners();
  }

  Future<void> _loadMissionsProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final dailyRerolled = await _ensureDailyMissionsForToday(prefs);
    final missionsJson = prefs.getString(_missionsStorageKey);

    if (missionsJson != null) {
      try {
        final savedProgressData = json.decode(missionsJson) as List<dynamic>;
        final updatedMissions = <MissionCategoryType, List<Mission>>{};

        _categorizedMissions.forEach((categoryType, templateMissions) {
          updatedMissions[categoryType] = templateMissions.map((template) {
            if (dailyRerolled && categoryType == MissionCategoryType.daily) {
              return template;
            }

            final savedData = savedProgressData.cast<Map?>().firstWhere(
                  (data) => data?['id'] == template.id,
                  orElse: () => null,
                );

            if (savedData == null) return template;
            return Mission.fromJsonData(
              Map<String, dynamic>.from(savedData),
              template,
            );
          }).toList();
        });

        _categorizedMissions = updatedMissions;
      } catch (error) {
        if (kDebugMode) {
          print('MissionManager: Błąd wczytywania misji: $error');
        }
      }
    }

    if (dailyRerolled) {
      await _saveMissionsProgress();
    }

    notifyListeners();
  }

  Future<void> _saveMissionsProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final missionsDataToSave = allMissions.map((mission) {
      return mission.toJson();
    }).toList();
    await prefs.setString(_missionsStorageKey, json.encode(missionsDataToSave));
  }

  Mission? _findMissionById(String missionId) {
    for (final missionList in _categorizedMissions.values) {
      for (final mission in missionList) {
        if (mission.id == missionId) return mission;
      }
    }
    return null;
  }

  Mission? _findDailyMissionByGroup(DailyMissionGroup group) {
    for (final mission in _categorizedMissions[MissionCategoryType.daily] ??
        const <Mission>[]) {
      if (mission.dailyGroup == group) return mission;
    }
    return null;
  }

  void _incrementDailyGroupProgress(
    DailyMissionGroup group, {
    int value = 1,
  }) {
    final mission = _findDailyMissionByGroup(group);
    if (mission == null) return;
    _incrementMissionProgress(missionId: mission.id, value: value);
  }

  void recordCompletedRound() {
    _incrementMissionProgress(missionId: MissionIds.completedRounds);
  }

  void recordAdWatched() {
    _incrementDailyGroupProgress(DailyMissionGroup.ads);
  }

  void recordBombUsed({required bool fromInventory}) {
    if (!fromInventory) return;
    _incrementDailyGroupProgress(DailyMissionGroup.bombs);
  }

  void recordUndoUsed({required bool fromInventory}) {
    if (!fromInventory) return;
    _incrementDailyGroupProgress(DailyMissionGroup.undos);
  }

  void record3x3Win({
    required bool isEasyLevel,
    required bool isMediumLevel,
    required bool isHardLevel,
  }) {
    if (isEasyLevel) {
      _incrementMissionProgress(missionId: MissionIds.stagedWins3x3);
    } else if (isMediumLevel) {
      _incrementMissionProgress(missionId: MissionIds.winOneGame3x3Medium);
    } else if (isHardLevel) {
      _incrementMissionProgress(missionId: MissionIds.winOneGame3x3Hard);
    }
  }

  void record3x3NoPowerWin({
    required bool isEasyLevel,
    required bool isMediumLevel,
    required bool isHardLevel,
  }) {
    if (isEasyLevel) {
      _incrementMissionProgress(missionId: MissionIds.winTwoGames3x3NoPower);
    } else if (isMediumLevel) {
      _incrementMissionProgress(
        missionId: MissionIds.winOneGame3x3MediumNoPower,
      );
    } else if (isHardLevel) {
      _incrementMissionProgress(
        missionId: MissionIds.winOneGame3x3HardNoPower,
      );
    }
  }

  void record3x3ScoreProgress(int scoreIncrease) {
    if (scoreIncrease <= 0) return;

    final mission = _findMissionById(MissionIds.stagedScoreBoard3x3);
    if (mission == null || mission.isFullyCompleted) {
      return;
    }

    if (mission.isClaimed && mission.resettable) {
      mission.isClaimed = false;
    }

    mission.currentProgress += scoreIncrease;
    _saveMissionsProgress();
    notifyListeners();
  }

  int _tilePointsForValue(int tileValue) {
    return switch (tileValue) {
      128 => 1,
      256 => 2,
      512 => 3,
      1024 => 5,
      2048 => 8,
      4096 => 15,
      8192 => 30,
      _ => 0,
    };
  }

  void record4x4TileCreated(int tileValue) {
    final tilePoints = _tilePointsForValue(tileValue);
    if (tilePoints > 0) {
      _incrementMissionProgress(
        missionId: MissionIds.stagedTilePointsBoard4x4,
        value: tilePoints,
      );
    }

    switch (tileValue) {
      case 256:
        _incrementMissionProgress(
          missionId: MissionIds.dailyTile256Board4x4,
        );
        break;
      case 512:
        _incrementMissionProgress(
          missionId: MissionIds.dailyTile512Board4x4,
        );
        break;
      case 1024:
        _incrementMissionProgress(
          missionId: MissionIds.dailyTile1024Board4x4,
        );
        break;
      case 2048:
        _incrementMissionProgress(
          missionId: MissionIds.dailyTile2048Board4x4,
        );
        break;
    }
  }

  void record5x5TileCreated(int tileValue) {
    final tilePoints = _tilePointsForValue(tileValue);
    if (tilePoints > 0) {
      _incrementMissionProgress(
        missionId: MissionIds.stagedTilePointsBoard5x5,
        value: tilePoints,
      );
    }

    switch (tileValue) {
      case 256:
        _incrementMissionProgress(
          missionId: MissionIds.dailyTile256Board5x5,
        );
        break;
      case 512:
        _incrementMissionProgress(
          missionId: MissionIds.dailyTile512Board5x5,
        );
        break;
      case 1024:
        _incrementMissionProgress(
          missionId: MissionIds.dailyTile1024Board5x5,
        );
        break;
      case 2048:
        _incrementMissionProgress(
          missionId: MissionIds.dailyTile2048Board5x5,
        );
        break;
    }
  }

  void record4x4ScoreProgress(int scoreIncrease) {
    if (scoreIncrease <= 0) return;

    final mission = _findMissionById(MissionIds.stagedScoreBoard4x4);
    if (mission == null || mission.isFullyCompleted) {
      return;
    }

    if (mission.isClaimed && mission.resettable) {
      mission.isClaimed = false;
    }

    mission.currentProgress += scoreIncrease;
    _saveMissionsProgress();
    notifyListeners();
  }

  void record5x5ScoreProgress(int scoreIncrease) {
    if (scoreIncrease <= 0) return;

    final mission = _findMissionById(MissionIds.stagedScoreBoard5x5);
    if (mission == null || mission.isFullyCompleted) {
      return;
    }

    if (mission.isClaimed && mission.resettable) {
      mission.isClaimed = false;
    }

    mission.currentProgress += scoreIncrease;
    _saveMissionsProgress();
    notifyListeners();
  }

  void recordAllBoardsScoreProgress(int scoreIncrease) {
    if (scoreIncrease <= 0) return;

    _incrementDailyGroupProgress(
      DailyMissionGroup.totalScore,
      value: scoreIncrease,
    );

    final mission = _findMissionById(MissionIds.stagedScoreAllBoards);
    if (mission == null || mission.isFullyCompleted) {
      return;
    }

    if (mission.isClaimed && mission.resettable) {
      mission.isClaimed = false;
    }

    mission.currentProgress += scoreIncrease;
    _saveMissionsProgress();
    notifyListeners();
  }

  void recordTileMerge() {
    _incrementDailyGroupProgress(DailyMissionGroup.merges);
  }

  void recordFinishedGame({required int boardSize, required int finalScore}) {
    final group = switch (boardSize) {
      4 => DailyMissionGroup.finalScore4x4,
      5 => DailyMissionGroup.finalScore5x5,
      _ => null,
    };
    if (group == null) return;

    final mission = _findDailyMissionByGroup(group);
    if (mission == null || mission.isFullyCompleted) return;

    final maxTarget = mission.isStaged
        ? mission.stageRequirements.last
        : mission.requiredProgress;
    final nextProgress =
        max(mission.currentProgress, finalScore).clamp(0, maxTarget);
    if (nextProgress == mission.currentProgress) return;

    mission.currentProgress = nextProgress;
    _saveMissionsProgress();
    notifyListeners();
  }

  void _incrementMissionProgress({required String missionId, int value = 1}) {
    final mission = _findMissionById(missionId);
    if (mission == null || mission.isFullyCompleted) {
      return;
    }

    if (mission.isStaged) {
      mission.currentProgress = (mission.currentProgress + value)
          .clamp(0, mission.stageRequirements.last);
      _saveMissionsProgress();
      notifyListeners();
      return;
    }

    if (!mission.canReceiveProgress) return;

    if (mission.isClaimed) {
      if (!mission.resettable) return;
      mission.currentProgress = 0;
      mission.isClaimed = false;
    }

    mission.currentProgress = (mission.currentProgress + value)
        .clamp(0, mission.activeRequiredProgress);
    _saveMissionsProgress();
    notifyListeners();
  }

  int? claimReward(BuildContext context, String missionId) {
    final mission = _findMissionById(missionId);
    if (mission == null) {
      showGameFeedbackToast(
        context,
        type: GameFeedbackType.error,
        icon: Icons.error_outline,
        message: context.l10n.t('mission.claimFailed'),
      );
      return null;
    }

    if (!mission.isCompletedAndNotClaimed) {
      showGameFeedbackToast(
        context,
        type: GameFeedbackType.warning,
        icon: Icons.hourglass_empty_outlined,
        message: context.l10n.t('mission.notReady'),
      );
      return null;
    }

    final playerPointsNotifier =
        Provider.of<PlayerPointsNotifier>(context, listen: false);
    final claimedReward = mission.activeReward;
    playerPointsNotifier.addPoints(claimedReward);

    mission.isClaimed = true;
    mission.moveToNextStageOrComplete();

    _saveMissionsProgress();
    notifyListeners();

    return claimedReward;
  }

  void prepareMissionStageForTesting(String missionId, int stageNumber) {
    if (!kDebugMode) return;

    final mission = _findMissionById(missionId);
    if (mission == null ||
        mission.categoryType == MissionCategoryType.daily ||
        (mission.taskType != MissionTaskType.wins &&
            mission.taskType != MissionTaskType.score &&
            mission.taskType != MissionTaskType.tiles) ||
        !mission.isStaged ||
        mission.totalStages != 100 ||
        stageNumber < 1 ||
        stageNumber > mission.totalStages) {
      return;
    }

    mission.currentStageIndex = stageNumber - 1;
    mission.currentProgress = mission.activeRequiredProgress;
    mission.isFullyCompleted = false;
    mission.isClaimed = false;
    _saveMissionsProgress();
    notifyListeners();
  }

  Future<void> resetAllMissionsProgress() async {
    _initializeMissionDefinitions();
    await _saveMissionsProgress();
    notifyListeners();
  }
}
