import 'package:firstgame/notifiers/player_points_notifier.dart';
import 'package:firstgame/notifiers/power_up_inventory_notifier.dart';
import 'package:firstgame/services/game_logic_manager.dart';
import 'package:firstgame/services/daily_spin_tracker.dart';
import 'package:firstgame/services/mission_manager.dart';
import 'package:firstgame/services/reward_draw_service.dart';
import 'package:firstgame/widgets/player_points_display.dart';
import 'package:firstgame/widgets/power_up_icon.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Reward draw weights fill the complete 100 percent range', () {
    expect(RewardDrawService.totalWeight, 100);

    const expectedBoundaryPrizes = {
      0: 'coins_20',
      29: 'coins_20',
      30: 'coins_30',
      54: 'coins_30',
      55: 'coins_40',
      69: 'coins_40',
      70: 'coins_50',
      79: 'coins_50',
      80: 'bomb_1',
      87: 'bomb_1',
      88: 'undo_1',
      95: 'undo_1',
      96: 'bomb_and_undo',
      99: 'bomb_and_undo',
    };

    for (final entry in expectedBoundaryPrizes.entries) {
      expect(RewardDrawService.prizeForRoll(entry.key).id, entry.value);
    }

    expect(
      RewardDrawService.wheelPrizes.map((prize) => prize.id),
      [
        'coins_20',
        'bomb_1',
        'coins_30',
        'undo_1',
        'coins_40',
        'bomb_and_undo',
        'coins_50',
      ],
    );
  });

  test('Daily spins reset when the calendar day changes', () async {
    final tracker = DailySpinTracker();
    final firstDay = DateTime(2026, 6, 21, 12);
    final nextDay = DateTime(2026, 6, 22, 0, 1);

    var status = await tracker.load(now: firstDay);
    expect(status.freeSpinUsed, isFalse);
    expect(status.adSpinUsed, isFalse);

    status = await tracker.useFreeSpin(now: firstDay);
    expect(status.freeSpinUsed, isTrue);
    status = await tracker.useAdSpin(now: firstDay);
    expect(status.allUsed, isTrue);

    status = await tracker.load(now: nextDay);
    expect(status.freeSpinUsed, isFalse);
    expect(status.adSpinUsed, isFalse);
  });

  testWidgets('Only the mini wheel opens the reward draw', (tester) async {
    final points = PlayerPointsNotifier();
    final inventory = PowerUpInventoryNotifier();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: points),
          ChangeNotifierProvider.value(value: inventory),
        ],
        child: MaterialApp(
          home: Scaffold(
            appBar: AppBar(actions: const [PlayerPointsDisplay()]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('player_points_balance')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reward_wheel_center_button')), findsNothing);

    await tester.tap(find.byKey(const Key('reward_draw_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('reward_wheel_center_button')), findsOneWidget);
    expect(find.text('Ostatnie losowania'), findsNothing);

    await tester.tap(find.byKey(const Key('reward_wheel_center_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2900));
    await tester.pump();

    expect(points.points + inventory.bombs + inventory.undos, greaterThan(0));
    await tester.pump(const Duration(milliseconds: 1300));
  });

  testWidgets('Power-up badges show zero and cap large inventory counts',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              PowerUpInventoryIcon(type: PowerUpIconType.bomb, count: 0),
              PowerUpInventoryIcon(
                type: PowerUpIconType.undo,
                count: 100,
                roundUsesLeft: 2,
                roundLimit: 3,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('0'), findsOneWidget);
    expect(find.text('99+'), findsOneWidget);
    expect(find.text('2/3'), findsOneWidget);
    expect(find.byType(Image), findsNWidgets(2));

    final roundBadge = tester.widget<Positioned>(
      find
          .ancestor(of: find.text('2/3'), matching: find.byType(Positioned))
          .first,
    );
    expect(roundBadge.left, 0);
    expect(roundBadge.bottom, 0);
    expect(roundBadge.top, isNull);
  });

  test('Mission reports completion only before reward is claimed', () {
    final mission = Mission(
      id: 'test_mission',
      title: 'Test Mission',
      description: 'Complete a test mission.',
      reward: 10,
      categoryType: MissionCategoryType.general,
      taskType: MissionTaskType.completedRounds,
      requiredProgress: 2,
      currentProgress: 2,
    );

    expect(mission.isCompleted, isTrue);
    expect(mission.isCompletedAndNotClaimed, isTrue);

    mission.isClaimed = true;

    expect(mission.isCompleted, isTrue);
    expect(mission.isCompletedAndNotClaimed, isFalse);
  });

  test('Power-up limits depend on board size', () {
    expect(GameLogicManager.powerUpLimitForBoard(3), 1);
    expect(GameLogicManager.powerUpLimitForBoard(4), 2);
    expect(GameLogicManager.powerUpLimitForBoard(5), 3);
  });

  test('Staged mission advances and finishes after last stage', () {
    final mission = Mission(
      id: 'staged_test',
      title: 'Staged Test',
      description: 'Complete staged mission.',
      reward: 1,
      categoryType: MissionCategoryType.board3x3,
      taskType: MissionTaskType.wins,
      requiredProgress: 1,
      currentProgress: 1,
      stageRequirements: [1, 5],
    );

    expect(mission.isCompletedAndNotClaimed, isTrue);
    mission.moveToNextStageOrComplete();

    expect(mission.currentStageNumber, 2);
    expect(mission.activeRequiredProgress, 5);
    expect(mission.currentProgress, 1);
    expect(mission.isFullyCompleted, isFalse);

    mission.currentProgress = 5;
    mission.moveToNextStageOrComplete();

    expect(mission.isFullyCompleted, isTrue);
    expect(mission.isCompletedAndNotClaimed, isFalse);
  });

  test('Extended staged mission resumes at the next new stage', () {
    final template = Mission(
      id: 'staged_test',
      title: 'Staged Test',
      description: 'Complete staged mission.',
      reward: 1,
      categoryType: MissionCategoryType.board3x3,
      taskType: MissionTaskType.wins,
      requiredProgress: 1,
      stageRequirements: [1, 5, 10],
    );

    final mission = Mission.fromJsonData({
      'currentProgress': 5,
      'currentStageIndex': 1,
      'isFullyCompleted': true,
      'isClaimed': true,
    }, template);

    expect(mission.currentStageNumber, 3);
    expect(mission.activeRequiredProgress, 10);
    expect(mission.currentProgress, 5);
    expect(mission.isFullyCompleted, isFalse);
    expect(mission.isClaimed, isFalse);
    expect(mission.canReceiveProgress, isTrue);
  });

  test('3x3 level wins update only their own mission group', () async {
    final manager = MissionManager();
    await manager.initialized;
    final stagedMission = manager
        .getMissionsForCategory(MissionCategoryType.board3x3)
        .firstWhere((mission) => mission.id == MissionIds.stagedWins3x3);
    final mediumMission = manager
        .getMissionsForCategory(MissionCategoryType.board3x3)
        .firstWhere((mission) => mission.id == MissionIds.winOneGame3x3Medium);
    final hardMission = manager
        .getMissionsForCategory(MissionCategoryType.board3x3)
        .firstWhere((mission) => mission.id == MissionIds.winOneGame3x3Hard);
    final mediumNoPowerMission = manager
        .getMissionsForCategory(MissionCategoryType.board3x3)
        .firstWhere(
            (mission) => mission.id == MissionIds.winOneGame3x3MediumNoPower);
    final hardNoPowerMission = manager
        .getMissionsForCategory(MissionCategoryType.board3x3)
        .firstWhere(
            (mission) => mission.id == MissionIds.winOneGame3x3HardNoPower);

    manager.record3x3Win(
      isEasyLevel: false,
      isMediumLevel: true,
      isHardLevel: false,
    );

    expect(stagedMission.currentProgress, 0);
    expect(mediumMission.currentProgress, 1);
    expect(hardMission.currentProgress, 0);

    manager.record3x3Win(
      isEasyLevel: false,
      isMediumLevel: false,
      isHardLevel: true,
    );

    expect(stagedMission.currentProgress, 0);
    expect(mediumMission.currentProgress, 1);
    expect(hardMission.currentProgress, 1);

    manager.record3x3NoPowerWin(
      isEasyLevel: false,
      isMediumLevel: true,
      isHardLevel: false,
    );
    manager.record3x3NoPowerWin(
      isEasyLevel: false,
      isMediumLevel: false,
      isHardLevel: true,
    );

    expect(mediumNoPowerMission.currentProgress, 1);
    expect(hardNoPowerMission.currentProgress, 1);
  });

  test('3x3 level missions share staged win requirements', () async {
    final manager = MissionManager();
    await manager.initialized;
    final missions =
        manager.getMissionsForCategory(MissionCategoryType.board3x3);
    final stagedIds = [
      MissionIds.stagedWins3x3,
      MissionIds.winTwoGames3x3NoPower,
      MissionIds.winOneGame3x3Medium,
      MissionIds.winOneGame3x3MediumNoPower,
      MissionIds.winOneGame3x3Hard,
      MissionIds.winOneGame3x3HardNoPower,
    ];
    List<int>? sharedRequirements;

    for (final id in stagedIds) {
      final mission = missions.firstWhere((mission) => mission.id == id);
      sharedRequirements ??= mission.stageRequirements;
      expect(mission.stageRequirements, sharedRequirements);
    }

    expect(sharedRequirements, isNotNull);
    expect(sharedRequirements, hasLength(100));
    expect(sharedRequirements!.take(5), [1, 3, 6, 10, 15]);
    expect(sharedRequirements[5], 21);
    expect(sharedRequirements[9], 51);
    expect(sharedRequirements[19], 171);
    expect(sharedRequirements[39], 556);
    expect(sharedRequirements[69], 1405);
    expect(sharedRequirements[99], 2472);
    for (var index = 1; index < sharedRequirements.length; index++) {
      expect(sharedRequirements[index],
          greaterThan(sharedRequirements[index - 1]));
    }

    expect(
      missions.any((mission) => mission.id == MissionIds.winTwoGames3x3),
      isFalse,
    );
  });

  test('3x3 win rewards keep exact regular and milestone pools', () async {
    final manager = MissionManager();
    await manager.initialized;
    final missions =
        manager.getMissionsForCategory(MissionCategoryType.board3x3);
    final missionIds = [
      MissionIds.stagedWins3x3,
      MissionIds.winTwoGames3x3NoPower,
      MissionIds.winOneGame3x3Medium,
      MissionIds.winOneGame3x3MediumNoPower,
      MissionIds.winOneGame3x3Hard,
      MissionIds.winOneGame3x3HardNoPower,
    ];
    final expectedTotals = [4900, 6100, 7300, 8800, 10500, 12400];
    final expectedMilestoneRewards = [
      [130, 235, 295, 495],
      [155, 295, 370, 620],
      [190, 350, 440, 745],
      [230, 425, 530, 895],
      [275, 510, 635, 1065],
      [325, 600, 750, 1255],
    ];
    final expectedMilestoneBonuses = [
      [100, 195, 245, 440],
      [120, 245, 305, 550],
      [145, 290, 365, 660],
      [175, 350, 440, 795],
      [210, 420, 525, 945],
      [250, 495, 620, 1115],
    ];

    for (var index = 0; index < missionIds.length; index++) {
      final mission =
          missions.firstWhere((mission) => mission.id == missionIds[index]);
      expect(mission.stageRewards, hasLength(100));
      expect(mission.stageBonuses, hasLength(100));
      expect(
        mission.stageRewards.fold(0, (sum, reward) => sum + reward),
        expectedTotals[index],
      );
      expect(
        [
          mission.stageRewards[24],
          mission.stageRewards[49],
          mission.stageRewards[74],
          mission.stageRewards[99],
        ],
        expectedMilestoneRewards[index],
      );
      expect(
        [
          mission.stageBonuses[24],
          mission.stageBonuses[49],
          mission.stageBonuses[74],
          mission.stageBonuses[99],
        ],
        expectedMilestoneBonuses[index],
      );
      expect(
        mission.stageBonuses
            .asMap()
            .entries
            .where((entry) => !const [24, 49, 74, 99].contains(entry.key))
            .every((entry) => entry.value == 0),
        isTrue,
      );
      expect(mission.stageRewards.every((reward) => reward % 5 == 0), isTrue);
    }

    expect(
      expectedTotals.fold(0, (sum, reward) => sum + reward),
      50000,
    );
  });

  test('3x3 cumulative score mission keeps overflow between stages', () async {
    final manager = MissionManager();
    await manager.initialized;
    final scoreMission = manager
        .getMissionsForCategory(MissionCategoryType.board3x3)
        .firstWhere((mission) => mission.id == MissionIds.stagedScoreBoard3x3);

    manager.record3x3ScoreProgress(6000);

    expect(scoreMission.currentProgress, 6000);
    expect(scoreMission.isCompletedAndNotClaimed, isTrue);

    scoreMission.moveToNextStageOrComplete();

    expect(scoreMission.currentStageNumber, 2);
    expect(scoreMission.activeRequiredProgress, 10100);
    expect(scoreMission.currentProgress, 6000);
  });

  test('4x4 cumulative score mission keeps overflow between stages', () async {
    final manager = MissionManager();
    await manager.initialized;
    final scoreMission = manager
        .getMissionsForCategory(MissionCategoryType.board4x4)
        .firstWhere((mission) => mission.id == MissionIds.stagedScoreBoard4x4);
    manager.record4x4ScoreProgress(6000);

    expect(scoreMission.currentProgress, 6000);
    expect(scoreMission.isCompletedAndNotClaimed, isTrue);

    scoreMission.moveToNextStageOrComplete();

    expect(scoreMission.currentStageNumber, 2);
    expect(scoreMission.activeRequiredProgress, 10100);
    expect(scoreMission.currentProgress, 6000);
  });

  test('5x5 cumulative score mission keeps overflow between stages', () async {
    final manager = MissionManager();
    await manager.initialized;
    final scoreMission = manager
        .getMissionsForCategory(MissionCategoryType.board5x5)
        .firstWhere((mission) => mission.id == MissionIds.stagedScoreBoard5x5);
    manager.record5x5ScoreProgress(6000);

    expect(scoreMission.currentProgress, 6000);
    expect(scoreMission.isCompletedAndNotClaimed, isTrue);

    scoreMission.moveToNextStageOrComplete();

    expect(scoreMission.currentStageNumber, 2);
    expect(scoreMission.activeRequiredProgress, 10100);
    expect(scoreMission.currentProgress, 6000);
  });

  test('Score missions share 100 stages and keep exact reward pools', () async {
    final manager = MissionManager();
    await manager.initialized;
    final missions = [
      manager.getMissionsForCategory(MissionCategoryType.board3x3).firstWhere(
          (mission) => mission.id == MissionIds.stagedScoreBoard3x3),
      manager.getMissionsForCategory(MissionCategoryType.board4x4).firstWhere(
          (mission) => mission.id == MissionIds.stagedScoreBoard4x4),
      manager.getMissionsForCategory(MissionCategoryType.board5x5).firstWhere(
          (mission) => mission.id == MissionIds.stagedScoreBoard5x5),
    ];
    final regularPools = [25000, 12000, 9000];
    final bonusPools = [5000, 5000, 3500];

    for (var index = 0; index < missions.length; index++) {
      final mission = missions[index];
      expect(mission.stageRequirements, hasLength(100));
      expect(mission.stageRequirements[0], 5000);
      expect(mission.stageRequirements[4], 26000);
      expect(mission.stageRequirements[9], 54500);
      expect(mission.stageRequirements[19], 119200);
      expect(mission.stageRequirements[24], 155300);
      expect(mission.stageRequirements[49], 373700);
      expect(mission.stageRequirements[74], 655300);
      expect(mission.stageRequirements[99], 1000000);
      expect(
        mission.stageBonuses.fold(0, (sum, bonus) => sum + bonus),
        bonusPools[index],
      );
      expect(
        mission.stageRewards.fold(0, (sum, reward) => sum + reward) -
            mission.stageBonuses.fold(0, (sum, bonus) => sum + bonus),
        regularPools[index],
      );
      expect(mission.stageRewards.every((reward) => reward % 5 == 0), isTrue);
    }

    expect(
      missions[0]
          .stageBonuses
          .asMap()
          .entries
          .where((entry) => entry.value > 0)
          .map((entry) => entry.key + 1),
      [10, 20, 30, 40, 50, 60, 70, 80, 90, 100],
    );
    for (final mission in missions.skip(1)) {
      expect(
        mission.stageBonuses
            .asMap()
            .entries
            .where((entry) => entry.value > 0)
            .map((entry) => entry.key + 1),
        [20, 40, 60, 80, 100],
      );
    }
  });

  test('Daily set contains 7 balanced random and 8 fixed missions', () async {
    final manager = MissionManager();
    await manager.initialized;

    final daily = manager.getMissionsForCategory(MissionCategoryType.daily);
    final random = daily.where((mission) => !mission.isFixedDaily).toList();
    final fixed = daily.where((mission) => mission.isFixedDaily).toList();

    expect(daily, hasLength(15));
    expect(random, hasLength(7));
    expect(fixed, hasLength(8));
    expect(random.map((mission) => mission.dailyGroup).toSet(), hasLength(7));
    expect(
      random
          .where((mission) =>
              mission.dailyDifficulty == DailyMissionDifficulty.easy)
          .length,
      2,
    );
    expect(
      random
          .where((mission) =>
              mission.dailyDifficulty == DailyMissionDifficulty.medium)
          .length,
      3,
    );
    expect(
      random
          .where((mission) =>
              mission.dailyDifficulty == DailyMissionDifficulty.hard)
          .length,
      2,
    );
    expect(
      manager.getMissionsForCategory(MissionCategoryType.general),
      isEmpty,
    );
    expect(
      manager.getMissionsForCategory(MissionCategoryType.board4x4),
      hasLength(2),
    );
    expect(
      manager.getMissionsForCategory(MissionCategoryType.board5x5),
      hasLength(2),
    );

    final expectedRequirements = <DailyMissionGroup, List<int>>{
      DailyMissionGroup.bombs: [3, 5, 10],
      DailyMissionGroup.undos: [3, 5, 10],
      DailyMissionGroup.ads: [5, 7, 10],
      DailyMissionGroup.merges: [500, 1000, 2000],
      DailyMissionGroup.finalScore4x4: [10000, 12500, 15000],
      DailyMissionGroup.finalScore5x5: [20000, 25000, 30000],
      DailyMissionGroup.totalScore: [20000, 35000, 50000],
    };
    final expectedRewards = <DailyMissionGroup, List<int>>{
      DailyMissionGroup.bombs: [60, 50, 100],
      DailyMissionGroup.undos: [45, 35, 70],
      DailyMissionGroup.ads: [35, 25, 40],
      DailyMissionGroup.merges: [20, 15, 25],
      DailyMissionGroup.finalScore4x4: [30, 25, 45],
      DailyMissionGroup.finalScore5x5: [30, 25, 45],
      DailyMissionGroup.totalScore: [50, 50, 50],
    };

    for (final mission in random) {
      final stageCount = mission.dailyDifficulty!.stageCount;
      expect(
        mission.stageRequirements,
        expectedRequirements[mission.dailyGroup]!.take(stageCount).toList(),
      );
      expect(
        mission.stageRewards,
        expectedRewards[mission.dailyGroup]!.take(stageCount).toList(),
      );
    }
  });

  test('Daily staged rewards use milestone deltas', () {
    final mission = Mission(
      id: 'daily_bombs_hard',
      title: 'TRUDNA',
      description: 'Use bombs.',
      reward: 60,
      categoryType: MissionCategoryType.daily,
      taskType: MissionTaskType.powerUps,
      requiredProgress: 3,
      stageRequirements: const [3, 5, 10],
      stageRewards: const [60, 50, 100],
      resettable: false,
    );

    expect(mission.activeReward, 60);
    mission.currentProgress = 10;
    mission.moveToNextStageOrComplete();
    expect(mission.currentStageNumber, 2);
    expect(mission.activeReward, 50);
    expect(mission.isCompletedAndNotClaimed, isTrue);
    mission.moveToNextStageOrComplete();
    expect(mission.currentStageNumber, 3);
    expect(mission.activeReward, 100);
    expect(mission.isCompletedAndNotClaimed, isTrue);
  });

  test('Only inventory power-ups progress daily power missions', () async {
    final manager = MissionManager();
    await manager.initialized;
    final daily = manager.getMissionsForCategory(MissionCategoryType.daily);
    final bombMission = daily.firstWhere(
      (mission) => mission.dailyGroup == DailyMissionGroup.bombs,
    );
    final undoMission = daily.firstWhere(
      (mission) => mission.dailyGroup == DailyMissionGroup.undos,
    );

    manager.recordBombUsed(fromInventory: false);
    manager.recordUndoUsed(fromInventory: false);
    expect(bombMission.currentProgress, 0);
    expect(undoMission.currentProgress, 0);

    manager.recordBombUsed(fromInventory: true);
    manager.recordUndoUsed(fromInventory: true);
    expect(bombMission.currentProgress, 1);
    expect(undoMission.currentProgress, 1);
  });

  test('Fixed daily tile missions count exact created tiles', () async {
    final manager = MissionManager();
    await manager.initialized;
    final daily = manager.getMissionsForCategory(MissionCategoryType.daily);
    final tile4x4 = daily.firstWhere(
      (mission) => mission.id == MissionIds.dailyTile512Board4x4,
    );
    final tile5x5 = daily.firstWhere(
      (mission) => mission.id == MissionIds.dailyTile2048Board5x5,
    );

    manager.record4x4TileCreated(512);
    manager.record4x4TileCreated(512);
    manager.record5x5TileCreated(2048);

    expect(tile4x4.currentProgress, 2);
    expect(tile5x5.currentProgress, 1);
    expect(tile5x5.isCompletedAndNotClaimed, isTrue);
  });

  test('Permanent tile-point missions use weighted tile values', () async {
    final manager = MissionManager();
    await manager.initialized;
    final tilePoints4x4 =
        manager.getMissionsForCategory(MissionCategoryType.board4x4).firstWhere(
              (mission) => mission.id == MissionIds.stagedTilePointsBoard4x4,
            );
    final tilePoints5x5 =
        manager.getMissionsForCategory(MissionCategoryType.board5x5).firstWhere(
              (mission) => mission.id == MissionIds.stagedTilePointsBoard5x5,
            );

    manager.record4x4TileCreated(128);
    manager.record4x4TileCreated(256);
    manager.record4x4TileCreated(512);
    manager.record5x5TileCreated(8192);

    expect(tilePoints4x4.currentProgress, 6);
    expect(tilePoints5x5.currentProgress, 30);
    expect(tilePoints4x4.stageRequirements, hasLength(100));
    expect(tilePoints5x5.stageRequirements, hasLength(100));
    expect(
      [
        tilePoints4x4.stageRequirements[0],
        tilePoints4x4.stageRequirements[4],
        tilePoints4x4.stageRequirements[9],
        tilePoints4x4.stageRequirements[49],
        tilePoints4x4.stageRequirements[99],
      ],
      [25, 170, 455, 6818, 25000],
    );
    expect(
      [
        tilePoints5x5.stageRequirements[0],
        tilePoints5x5.stageRequirements[4],
        tilePoints5x5.stageRequirements[9],
        tilePoints5x5.stageRequirements[49],
        tilePoints5x5.stageRequirements[99],
      ],
      [50, 321, 818, 11162, 40000],
    );
    expect(
      tilePoints4x4.stageRewards.fold(0, (sum, reward) => sum + reward) -
          tilePoints4x4.stageBonuses.fold(0, (sum, bonus) => sum + bonus),
      8000,
    );
    expect(
      tilePoints5x5.stageRewards.fold(0, (sum, reward) => sum + reward) -
          tilePoints5x5.stageBonuses.fold(0, (sum, bonus) => sum + bonus),
      6000,
    );
    expect(
      tilePoints4x4.stageBonuses.fold(0, (sum, bonus) => sum + bonus),
      4000,
    );
    expect(
      tilePoints5x5.stageBonuses.fold(0, (sum, bonus) => sum + bonus),
      2500,
    );
    for (final mission in [tilePoints4x4, tilePoints5x5]) {
      expect(
        mission.stageBonuses
            .asMap()
            .entries
            .where((entry) => entry.value > 0)
            .map((entry) => entry.key + 1),
        [20, 40, 60, 80, 100],
      );
      expect(mission.stageRewards.every((reward) => reward % 5 == 0), isTrue);
    }
  });

  test('Finished-game and total-score daily missions track separately',
      () async {
    final manager = MissionManager();
    await manager.initialized;
    final daily = manager.getMissionsForCategory(MissionCategoryType.daily);
    final final4x4 = daily.firstWhere(
      (mission) => mission.dailyGroup == DailyMissionGroup.finalScore4x4,
    );
    final totalScore = daily.firstWhere(
      (mission) => mission.dailyGroup == DailyMissionGroup.totalScore,
    );

    manager.recordAllBoardsScoreProgress(1234);
    expect(totalScore.currentProgress, 1234);
    expect(final4x4.currentProgress, 0);

    final finalTarget = final4x4.stageRequirements.last;
    manager.recordFinishedGame(
      boardSize: 4,
      finalScore: finalTarget + 1000,
    );
    expect(final4x4.currentProgress, finalTarget);
    manager.recordFinishedGame(boardSize: 4, finalScore: 9000);
    expect(final4x4.currentProgress, finalTarget);
  });

  test('Repeatable mission resets progress after completion', () {
    final mission = Mission(
      id: 'repeatable_test',
      title: 'Repeatable Test',
      description: 'Complete repeatable mission.',
      reward: 1,
      categoryType: MissionCategoryType.general,
      taskType: MissionTaskType.powerUps,
      requiredProgress: 1,
      currentProgress: 1,
    );

    expect(mission.isCompletedAndNotClaimed, isTrue);
    mission.moveToNextStageOrComplete();

    expect(mission.currentProgress, 0);
    expect(mission.isClaimed, isFalse);
    expect(mission.isCompletedAndNotClaimed, isFalse);
  });

  test('Daily mission stays claimed after reward', () {
    final mission = Mission(
      id: 'daily_test',
      title: 'Daily Test',
      description: 'Complete daily mission.',
      reward: 1,
      categoryType: MissionCategoryType.daily,
      taskType: MissionTaskType.ads,
      requiredProgress: 1,
      currentProgress: 1,
      resettable: false,
    );

    expect(mission.isCompletedAndNotClaimed, isTrue);
    mission.isClaimed = true;
    mission.moveToNextStageOrComplete();

    expect(mission.currentProgress, 1);
    expect(mission.isCompleted, isTrue);
    expect(mission.isClaimed, isTrue);
    expect(mission.isCompletedAndNotClaimed, isFalse);
    expect(mission.canReceiveProgress, isFalse);
  });

  test('Repeatable claimed mission can receive new progress', () {
    final mission = Mission(
      id: 'repeatable_claimed_test',
      title: 'Repeatable Claimed Test',
      description: 'Complete repeatable mission again.',
      reward: 1,
      categoryType: MissionCategoryType.general,
      taskType: MissionTaskType.powerUps,
      requiredProgress: 1,
      currentProgress: 1,
      isClaimed: true,
    );

    expect(mission.canReceiveProgress, isTrue);
  });
}
