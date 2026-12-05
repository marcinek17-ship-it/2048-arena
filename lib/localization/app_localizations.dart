import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  const AppLocalizations(this.locale);

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const supportedLocales = [
    Locale('en'),
    Locale('pl'),
  ];

  static Locale resolveLocale(Locale? locale, Iterable<Locale> supported) {
    if (locale?.languageCode == 'pl') return const Locale('pl');
    return const Locale('en');
  }

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        const AppLocalizations(Locale('pl'));
  }

  bool get isPl => locale.languageCode == 'pl';

  String t(String key) {
    final values = isPl ? _pl : _en;
    return values[key] ?? _en[key] ?? key;
  }

  String backgroundName(String id, String fallback) {
    return t('background.$id').replaceIfMissing(fallback);
  }

  String productName(String id, String fallback) {
    return t('shop.product.$id').replaceIfMissing(fallback);
  }

  String themeName(String id, String fallback) {
    return t('shop.theme.$id.name').replaceIfMissing(fallback);
  }

  String themeDescription(String id, String fallback) {
    return t('shop.theme.$id.description').replaceIfMissing(fallback);
  }

  String prizeLabel(String id, String fallback) {
    return t('reward.prize.$id').replaceIfMissing(fallback);
  }

  String missionTitle(String id, String fallback) {
    return t('mission.$id.title').replaceIfMissing(fallback);
  }

  String missionDescription(String id, String fallback) {
    final translated = t('mission.$id.description');
    if (translated != 'mission.$id.description') return translated;

    if (id.startsWith('daily_bombs_')) {
      return isPl ? 'Używaj bomb z ekwipunku.' : 'Use bombs from inventory.';
    }
    if (id.startsWith('daily_undos_')) {
      return isPl ? 'Używaj cofnięć z ekwipunku.' : 'Use undos from inventory.';
    }
    if (id.startsWith('daily_ads_')) {
      return isPl ? 'Oglądaj reklamy.' : 'Watch ads.';
    }
    if (id.startsWith('daily_merges_')) {
      return isPl
          ? 'Łącz kafelki na dowolnej planszy.'
          : 'Merge tiles on any board.';
    }
    if (id.startsWith('daily_finalScore4x4_')) {
      return isPl
          ? 'Zakończ rundę 4x4 z celem punktowym.'
          : 'Finish a 4x4 round with the target score.';
    }
    if (id.startsWith('daily_finalScore5x5_')) {
      return isPl
          ? 'Zakończ rundę 5x5 z celem punktowym.'
          : 'Finish a 5x5 round with the target score.';
    }
    if (id.startsWith('daily_totalScore_')) {
      return isPl
          ? 'Zbieraj punkty na wszystkich planszach.'
          : 'Collect points on all boards.';
    }

    final fixedTileMatch =
        RegExp(r'daily_tile_(\d+)_(\d)x\d_v2').firstMatch(id);
    if (fixedTileMatch != null) {
      final tile = fixedTileMatch.group(1)!;
      final board = fixedTileMatch.group(2)!;
      final count = tile == '2048' ? 1 : (tile == '1024' ? 3 : 5);
      final countTextPl = count == 1 ? 'raz' : '$count razy';
      final countTextEn = count == 1 ? 'once' : '$count times';
      return isPl
          ? 'Utwórz kafelek $tile na ${board}x$board ($countTextPl).'
          : 'Create tile $tile $countTextEn on ${board}x$board.';
    }

    return fallback;
  }

  String stageLabel(int current, int total) {
    return isPl ? 'Etap $current / $total' : 'Stage $current / $total';
  }

  String progressLabel(int current, int total) => '$current / $total';

  String missingPoints(int amount) {
    return isPl
        ? 'Masz za mało punktów M. Brakuje $amount M.'
        : 'Not enough M points. Missing $amount M.';
  }

  String bought(String itemName) {
    return isPl ? 'Kupiono: $itemName.' : 'Bought: $itemName.';
  }

  String claimedReward(int amount) {
    return isPl ? 'Odebrano $amount M.' : 'Claimed $amount M.';
  }

  String powerLimitReached(String powerName, int used, int limit) {
    return isPl
        ? 'Limit $powerName w tej rundzie: $used / $limit.'
        : '$powerName limit this round: $used / $limit.';
  }

  String scorePoints(int points) => isPl ? '$points pkt' : '$points pts';

  String targetScoreLabel(int score) => isPl ? '$score pkt' : '$score pts';

  String yourScore(int score) =>
      isPl ? 'Twój wynik: $score' : 'Your score: $score';

  String bestScoreForBoard(int boardSize, int score) {
    return isPl
        ? 'Najlepszy wynik (${boardSize}x$boardSize): $score'
        : 'Best score (${boardSize}x$boardSize): $score';
  }

  String tryAgainForTarget(int target) {
    return isPl
        ? 'Spróbuj ponownie, aby osiągnąć $target punktów!'
        : 'Try again to reach $target points!';
  }

  String winDialogContent(int score, String difficulty, int wins) {
    return isPl
        ? 'Gratulacje! Osiągnąłeś $score punktów.\nLiczba zwycięstw ($difficulty): $wins'
        : 'Congrats! You reached $score points.\nWins ($difficulty): $wins';
  }

  String tilePointsRow(int tile, int points) {
    return isPl ? 'Kafelek $tile' : 'Tile $tile';
  }

  String dailyDifficulty(String difficultyName) {
    return switch (difficultyName) {
      'easy' => t('daily.easy'),
      'medium' => t('daily.medium'),
      'hard' => t('daily.hard'),
      _ => t('daily.daily'),
    };
  }
}

extension AppLocalizationsContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return locale.languageCode == 'pl' || locale.languageCode == 'en';
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(
      locale.languageCode == 'pl' ? const Locale('pl') : const Locale('en'),
    );
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension _MissingFallback on String {
  String replaceIfMissing(String fallback) {
    return startsWith('mission.') ||
            startsWith('shop.') ||
            startsWith('reward.') ||
            startsWith('background.')
        ? fallback
        : this;
  }
}

const Map<String, String> _pl = {
  'app.title': '2048 Fusion',
  'error.title': 'Błąd',
  'error.routeNotFound': 'Nie znaleziono trasy',
  'common.ok': 'OK',
  'common.cancel': 'Anuluj',
  'common.close': 'Zamknij',
  'common.soon': 'Wkrótce',
  'common.active': 'Aktywny',
  'common.finished': 'Zakończone',
  'common.inProgress': 'W trakcie',
  'common.claim': 'Odbierz',
  'common.understand': 'Rozumiem',
  'common.loading': 'Ładowanie',
  'common.board': 'Plansza',
  'common.boards': 'Plansze',
  'common.newGame': 'Nowa gra',
  'common.mainMenu': 'Menu główne',
  'common.nextGame': 'Następna gra',
  'common.startNew': 'Rozpocznij nową',
  'common.stageTest': 'Test etapu misji',
  'common.setTestStage': 'Ustaw etap do testów',
  'common.bonus': 'BONUS',
  'main.play': 'Graj',
  'main.missions': 'Misje',
  'main.shop': 'Sklep',
  'main.settings': 'Ustawienia',
  'main.online': 'Online',
  'main.onlineSubtitle': 'Arena testowa z botem',
  'main.offline': 'Offline',
  'main.offlineSubtitle': 'Klasyczne plansze 2048',
  'main.chooseMode': 'Wybierz tryb',
  'firstLaunch.title': 'Jak grać',
  'firstLaunch.boardsTitle': 'Plansze',
  'firstLaunch.boardsDescription':
      'Na planszy 3x3 wybierasz poziom Easy, Medium albo Hard i grasz o zwycięstwa. Plansze 4x4 i 5x5 są nastawione na wynik i rekord.',
  'firstLaunch.missionsTitle': 'Misje',
  'firstLaunch.missionsDescription':
      'Wykonuj misje, odbieraj monety i przechodź przez kolejne etapy. Misje dzienne odnawiają się po północy.',
  'firstLaunch.shopTitle': 'Sklep',
  'firstLaunch.shopDescription':
      'Monety wydasz na bomby i cofnięcia. Motywy są przygotowane jako miejsce na przyszłe aktualizacje.',
  'firstLaunch.powerUpsTitle': 'Power-upy',
  'firstLaunch.powerUpsDescription':
      'Bomba usuwa wybrany kafelek, a cofnięcie przywraca poprzedni ruch. Limity na rundę: 3x3 = 1, 4x4 = 2, 5x5 = 3.',
  'firstLaunch.rewardsTitle': 'Nagrody',
  'firstLaunch.rewardsDescription':
      'Codzienne koło daje jedno darmowe losowanie. Dodatkowe losowanie może być dostępne za reklamę.',
  'firstLaunch.skip': 'Pomiń',
  'firstLaunch.next': 'Dalej',
  'firstLaunch.start': 'Zaczynam',
  'board.title': 'Wybierz planszę',
  'board.chooseDifficulty': 'Wybierz planszę',
  'board.choose3x3': 'Wybierz poziom 3x3',
  'board.easy': 'Łatwa',
  'board.standard': 'Standard',
  'board.hard': 'Trudna',
  'board.expert': 'Ekspert',
  'board.soon': 'Wkrótce',
  'settings.title': 'Ustawienia',
  'settings.sound': 'Dźwięk',
  'settings.soundEffects': 'Efekty dźwiękowe',
  'settings.soundEffectsDescription': 'Dźwięki ruchów, wygranej i końca gry.',
  'settings.music': 'Muzyka w tle',
  'settings.background': 'Tło',
  'settings.chooseBackground': 'Wybierz tło',
  'settings.help': 'Pomoc',
  'settings.howToPlay': 'Jak grać',
  'settings.howToPlaySubtitle': 'Krótki poradnik do plansz, misji i nagród.',
  'settings.gameInfo': 'Informacje o grze',
  'settings.gameInfoSubtitle': 'Wersja, twórca i zapis postępu.',
  'settings.gameInfoContent': '2048 Fusion\n'
      'Wersja: 1.0.0\n'
      'Twórca: ProjectM Studio\n\n'
      '2048 Fusion to gra logiczna z planszami 3x3, 4x4 i 5x5, misjami, power-upami, sklepem i codziennym kołem nagród.\n\n'
      'Postęp gry zapisuje się lokalnie na tym urządzeniu. Gra nie wymaga konta ani logowania.',
  'settings.dailyMissions': 'Misje dzienne',
  'settings.dailyMissionsSubtitle': 'Jak działają codzienne zadania.',
  'settings.dailyMissionsContent':
      'Misje dzienne odnawiają się codziennie po północy. Część misji jest stała, a część jest losowana na dany dzień.',
  'settings.adsRewards': 'Reklamy i nagrody',
  'settings.adsRewardsSubtitle': 'Informacje o reklamach z nagrodą.',
  'settings.adsRewardsContent':
      'Reklamy z nagrodą są opcjonalne. Po obejrzeniu reklamy gra może przyznać power-up albo dodatkowe losowanie, jeśli dana opcja jest dostępna.',
  'settings.links': 'Kontakt i social media',
  'settings.contact': 'Kontakt',
  'settings.contactSubtitle': 'Napisz do ProjectM Studio.',
  'settings.contactContent': 'Kontakt: projectmstudio.contact@gmail.com',
  'settings.documents': 'Prywatność i dokumenty',
  'settings.adPrivacyOptions': 'Ustawienia prywatności reklam',
  'settings.adPrivacyOptionsSubtitle': 'Zarządzaj zgodami dotyczącymi reklam.',
  'settings.adPrivacyOptionsUnavailable':
      'Ustawienia prywatności reklam nie są teraz dostępne.',
  'settings.privacyPolicy': 'Polityka prywatności',
  'settings.privacyPolicySubtitle': 'Otwórz dokument online.',
  'settings.toCompleteBeforeRelease': 'Do uzupełnienia przed publikacją.',
  'settings.privacyPolicyContent':
      'Polityka prywatności jest dostępna online i opisuje lokalny zapis postępu, reklamy AdMob oraz kontakt do autora.',
  'settings.terms': 'Warunki użytkowania',
  'settings.termsSubtitle': 'Otwórz dokument online.',
  'settings.termsContent':
      'Warunki użytkowania są dostępne online i opisują zasady korzystania z gry, monet, reklam i nagród.',
  'settings.version': 'Wersja',
  'settings.linkFailed': 'Nie udało się otworzyć linku.',
  'background.classic': 'Klasyczne',
  'background.night': 'Nocne',
  'background.mint': 'Mięta',
  'background.gold': 'Złote',
  'shop.title': 'Sklep',
  'shop.powerUps': 'Power-upy',
  'shop.themes': 'Motywy',
  'shop.bombs': 'Bomby',
  'shop.undos': 'Cofnięcia',
  'shop.product.bomb_1': 'Bomba x1',
  'shop.product.bomb_3': 'Pakiet x3 bomb',
  'shop.product.undo_1': 'Cofnięcie x1',
  'shop.product.undo_3': 'Pakiet x3 cofnięć',
  'shop.theme.classic.name': 'Klasyczny',
  'shop.theme.classic.description': 'Domyślny wygląd planszy 2048.',
  'shop.theme.neon.name': 'Ciemny Neon',
  'shop.theme.neon.description': 'Kontrastowy motyw do nocnej gry.',
  'shop.theme.forest.name': 'Leśny',
  'shop.theme.forest.description': 'Spokojny zielony motyw planszy.',
  'shop.theme.ice.name': 'Lodowy',
  'shop.theme.ice.description': 'Chłodne kolory i jasne kafelki.',
  'shop.theme.fire.name': 'Ognisty',
  'shop.theme.fire.description': 'Ciepły motyw z mocniejszymi kolorami.',
  'missions.title': 'Misje',
  'missions.daily': 'Dzienne',
  'missions.empty': 'Brak misji.',
  'missions.dailyInfoTitle': 'Misje dzienne',
  'missions.dailyInfoContent':
      'Codziennie otrzymujesz 7 losowanych misji oraz 8 stałych misji kafelkowych. Łatwa misja ma 1 etap, średnia 2, a trudna 3. Nowy zestaw pojawia się o północy.',
  'missions.rerollDebug': 'Wylosuj ponownie do testów',
  'missions.dailyHelpTooltip': 'Jak działają misje dzienne',
  'missions.randomToday': 'Wylosowane dzisiaj',
  'missions.tiles4x4': 'Kafelki 4x4',
  'missions.tiles5x5': 'Kafelki 5x5',
  'missions.tilePoints': 'Punkty kafelkowe',
  'missions.tilePointsTooltip': 'Przelicznik punktów kafelkowych',
  'missions.chooseBoard': 'Wybierz planszę',
  'missions.allStagesFinished': 'Wszystkie etapy zakończone',
  'mission.claimFailed': 'Nie udało się odebrać nagrody.',
  'mission.notReady': 'Misja nie jest jeszcze gotowa.',
  'daily.easy': 'ŁATWA',
  'daily.medium': 'ŚREDNIA',
  'daily.hard': 'TRUDNA',
  'daily.daily': 'DZIENNA',
  'daily.fixed': 'STAŁA',
  'reward.title': 'Nagroda dzienna',
  'reward.drawing': 'Losowanie...',
  'reward.freeSpin': 'Darmowe losowanie',
  'reward.adSpin': 'Losuj za reklamę',
  'reward.usedToday': 'Wykorzystano na dziś',
  'reward.testSpin': 'Losuj testowo',
  'reward.resetMidnight': 'Reset o północy',
  'reward.chances': 'Szanse',
  'reward.drawTooltip': 'Losowanie',
  'reward.spinShort': 'Losuj',
  'reward.adShort': 'Reklama',
  'reward.tomorrowShort': 'Jutro',
  'reward.comeBackTomorrow': 'Wróć jutro po nowe losowanie.',
  'reward.adConfirmTitle': 'Losowanie za reklamę',
  'reward.adConfirmContent':
      'Obejrzyj reklamę, żeby zakręcić kołem jeszcze raz.',
  'reward.prize.coins_20': '20 monet',
  'reward.prize.coins_30': '30 monet',
  'reward.prize.coins_40': '40 monet',
  'reward.prize.coins_50': '50 monet',
  'reward.prize.bomb_1': '1 bomba',
  'reward.prize.undo_1': '1 cofnięcie',
  'reward.prize.bomb_and_undo': 'Bomba + cofnięcie',
  'ads.notReady': 'Reklama nie jest jeszcze gotowa. Spróbuj za chwilę.',
  'game.initErrorTitle': 'Błąd inicjalizacji planszy',
  'game.initErrorContent':
      'Nie udało się zainicjować planszy.\nSpróbuj ponownie z menu głównego.',
  'game.loading': 'Ładowanie gry',
  'game.loadingBoardError': 'Błąd ładowania planszy',
  'game.gameOver': 'Koniec gry!',
  'game.score': 'Wynik',
  'game.best': 'Najlepszy',
  'game.wins': 'Zwycięstwa',
  'game.noMoves': 'Brak ruchów',
  'game.youWon': 'Wygrałeś!',
  'game.winBanner': 'WYGRANA',
  'game.newGameQuestion': 'Nowa gra?',
  'game.newGameConfirm':
      'Czy na pewno chcesz rozpocząć nową grę? Obecny zapis tej planszy zostanie zastąpiony.',
  'game.unfinishedGameConfirm':
      'Obecna gra nie jest zakończona. Czy na pewno chcesz rozpocząć nową?',
  'game.emptyBombTile': 'Nie można użyć bomby na pustym polu.',
  'game.undoBlockedByBomb': 'Nie można cofnąć ruchu w trybie bomby.',
  'game.noUndo': 'Nie ma ruchu do cofnięcia.',
  'game.undoDone': 'Ruch cofnięty. Cofnięcia:',
  'game.undoAdDone': 'Ruch cofnięty za reklamę.',
  'game.chooseTileToRemove': 'Wybierz kafelek do usunięcia.',
  'game.bombUsed': 'Bomba użyta.',
  'game.chooseMethod': 'Wybierz sposób',
  'game.inventory': 'Ekwipunek',
  'game.ad': 'Reklama',
  'game.or': 'czy',
  'game.noInventory': 'Brak',
  'game.usePurchasedUndo': 'Użyj kupionego cofnięcia',
  'game.noPurchasedUndos': 'Brak kupionych cofnięć',
  'game.undoForAd': 'Cofnij ruch za reklamę',
  'game.usePurchasedBomb': 'Użyj kupionej bomby',
  'game.noPurchasedBombs': 'Brak kupionych bomb',
  'game.bombForAd': 'Użyj bomby za reklamę',
  'game.cancelBombMode': 'Anuluj tryb bomby',
  'game.finishBombModeFirst':
      'Zakończ lub anuluj tryb bomby przed rozpoczęciem nowej gry.',
  'game.bombs': 'bomb',
  'game.undos': 'cofnięć',
  'game.bombTooltip': 'Bomba',
  'game.undoTooltip': 'Cofnięcie',
  'game.limit': 'Limit',
  'mission.staged_score_all_boards_v1.title': 'SUMA PUNKTÓW',
  'mission.staged_score_all_boards_v1.description':
      'Punkty zebrane ze wszystkich plansz.',
  'mission.watch_one_ad_v1.description': 'Obejrzyj 3 reklamy.',
  'mission.use_one_bomb_v1.description': 'Użyj 3 bomb.',
  'mission.use_one_undo_v1.description': 'Użyj 3 cofnięć.',
  'mission.staged_score_3x3_v1.description': 'Zbieraj punkty na 3x3.',
  'mission.staged_wins_3x3_v1.description': 'Wygrywaj na 3x3 Easy.',
  'mission.win_two_games_3x3_no_power_v1.description':
      'Wygrywaj bez powerów na 3x3 Easy.',
  'mission.win_one_game_3x3_medium_v1.description': 'Wygrywaj na 3x3 Medium.',
  'mission.win_one_game_3x3_medium_no_power_v1.description':
      'Wygrywaj bez powerów na 3x3 Medium.',
  'mission.win_one_game_3x3_hard_v1.description': 'Wygrywaj na 3x3 Hard.',
  'mission.win_one_game_3x3_hard_no_power_v1.description':
      'Wygrywaj bez powerów na 3x3 Hard.',
  'mission.staged_score_4x4_v1.description': 'Zbieraj punkty na 4x4.',
  'mission.staged_score_5x5_v1.description': 'Zbieraj punkty na 5x5.',
  'mission.staged_tile_points_4x4_v1.description':
      'Zbieraj punkty za kafelki 4x4.',
  'mission.staged_tile_points_5x5_v1.description':
      'Zbieraj punkty za kafelki 5x5.',
};
const Map<String, String> _en = {
  'app.title': '2048 Fusion',
  'error.title': 'Error',
  'error.routeNotFound': 'Route not found',
  'common.ok': 'OK',
  'common.cancel': 'Cancel',
  'common.close': 'Close',
  'common.soon': 'Soon',
  'common.active': 'Active',
  'common.finished': 'Finished',
  'common.inProgress': 'In progress',
  'common.claim': 'Claim',
  'common.understand': 'Got it',
  'common.loading': 'Loading',
  'common.board': 'Board',
  'common.boards': 'Boards',
  'common.newGame': 'New Game',
  'common.mainMenu': 'Main Menu',
  'common.nextGame': 'Next Game',
  'common.startNew': 'Start New',
  'common.stageTest': 'Mission stage test',
  'common.setTestStage': 'Set test stage',
  'common.bonus': 'BONUS',
  'main.play': 'Play',
  'main.missions': 'Missions',
  'main.shop': 'Shop',
  'main.settings': 'Settings',
  'main.online': 'Online',
  'main.onlineSubtitle': 'Test arena with a bot',
  'main.offline': 'Offline',
  'main.offlineSubtitle': 'Classic 2048 boards',
  'main.chooseMode': 'Choose mode',
  'firstLaunch.title': 'How to play',
  'firstLaunch.boardsTitle': 'Boards',
  'firstLaunch.boardsDescription':
      'On 3x3 you choose Easy, Medium or Hard and play for wins. The 4x4 and 5x5 boards focus on score and records.',
  'firstLaunch.missionsTitle': 'Missions',
  'firstLaunch.missionsDescription':
      'Complete missions, claim coins and move through the next stages. Daily missions refresh after midnight.',
  'firstLaunch.shopTitle': 'Shop',
  'firstLaunch.shopDescription':
      'Spend coins on bombs and undos. Themes are prepared as a place for future updates.',
  'firstLaunch.powerUpsTitle': 'Power-ups',
  'firstLaunch.powerUpsDescription':
      'Bomb removes a chosen tile, and undo restores the previous move. Per-round limits: 3x3 = 1, 4x4 = 2, 5x5 = 3.',
  'firstLaunch.rewardsTitle': 'Rewards',
  'firstLaunch.rewardsDescription':
      'The daily wheel gives one free spin. An extra spin may be available for watching an ad.',
  'firstLaunch.skip': 'Skip',
  'firstLaunch.next': 'Next',
  'firstLaunch.start': 'Start',
  'board.title': 'Choose board',
  'board.chooseDifficulty': 'Choose board',
  'board.choose3x3': 'Choose 3x3 level',
  'board.easy': 'Easy',
  'board.standard': 'Standard',
  'board.hard': 'Hard',
  'board.expert': 'Expert',
  'board.soon': 'Soon',
  'settings.title': 'Settings',
  'settings.sound': 'Sound',
  'settings.soundEffects': 'Sound effects',
  'settings.soundEffectsDescription': 'Move, win and game over sounds.',
  'settings.music': 'Background music',
  'settings.background': 'Background',
  'settings.chooseBackground': 'Choose background',
  'settings.help': 'Help',
  'settings.howToPlay': 'How to play',
  'settings.howToPlaySubtitle':
      'A quick guide to boards, missions and rewards.',
  'settings.gameInfo': 'Game info',
  'settings.gameInfoSubtitle': 'Version, creator and saved progress.',
  'settings.gameInfoContent': '2048 Fusion\n'
      'Version: 1.0.0\n'
      'Creator: ProjectM Studio\n\n'
      '2048 Fusion is a puzzle game with 3x3, 4x4 and 5x5 boards, missions, power-ups, a shop and a daily reward wheel.\n\n'
      'Progress is saved locally on this device. The game does not require an account or login.',
  'settings.dailyMissions': 'Daily missions',
  'settings.dailyMissionsSubtitle': 'How daily tasks work.',
  'settings.dailyMissionsContent':
      'Daily missions refresh every day after midnight. Some missions are fixed and some are randomly selected for the day.',
  'settings.adsRewards': 'Ads and rewards',
  'settings.adsRewardsSubtitle': 'Information about rewarded ads.',
  'settings.adsRewardsContent':
      'Rewarded ads are optional. After watching an ad, the game can grant a power-up or an extra spin if that option is available.',
  'settings.links': 'Contact and social media',
  'settings.contact': 'Contact',
  'settings.contactSubtitle': 'Contact ProjectM Studio.',
  'settings.contactContent': 'Contact: projectmstudio.contact@gmail.com',
  'settings.documents': 'Privacy and legal',
  'settings.adPrivacyOptions': 'Ad privacy settings',
  'settings.adPrivacyOptionsSubtitle': 'Manage consent choices related to ads.',
  'settings.adPrivacyOptionsUnavailable':
      'Ad privacy settings are not available right now.',
  'settings.privacyPolicy': 'Privacy Policy',
  'settings.privacyPolicySubtitle': 'Open the online document.',
  'settings.toCompleteBeforeRelease': 'To be completed before release.',
  'settings.privacyPolicyContent':
      'The privacy policy is available online and describes local progress storage, AdMob ads and author contact.',
  'settings.terms': 'Terms of Use',
  'settings.termsSubtitle': 'Open the online document.',
  'settings.termsContent':
      'The Terms of Use are available online and describe the rules for using the game, coins, ads and rewards.',
  'settings.version': 'Version',
  'settings.linkFailed': 'Could not open the link.',
  'background.classic': 'Classic',
  'background.night': 'Night',
  'background.mint': 'Mint',
  'background.gold': 'Gold',
  'shop.title': 'Shop',
  'shop.powerUps': 'Power-ups',
  'shop.themes': 'Themes',
  'shop.bombs': 'Bombs',
  'shop.undos': 'Undos',
  'shop.product.bomb_1': 'Bomb x1',
  'shop.product.bomb_3': 'Pack x3 bombs',
  'shop.product.undo_1': 'Undo x1',
  'shop.product.undo_3': 'Pack x3 undos',
  'shop.theme.classic.name': 'Classic',
  'shop.theme.classic.description': 'Default 2048 board look.',
  'shop.theme.neon.name': 'Dark Neon',
  'shop.theme.neon.description': 'High contrast theme for night play.',
  'shop.theme.forest.name': 'Forest',
  'shop.theme.forest.description': 'Calm green board theme.',
  'shop.theme.ice.name': 'Ice',
  'shop.theme.ice.description': 'Cool colors and bright tiles.',
  'shop.theme.fire.name': 'Fire',
  'shop.theme.fire.description': 'Warm theme with stronger colors.',
  'missions.title': 'Missions',
  'missions.daily': 'Daily',
  'missions.empty': 'No missions.',
  'missions.dailyInfoTitle': 'Daily missions',
  'missions.dailyInfoContent':
      'Every day you get 7 random missions and 8 fixed tile missions. Easy missions have 1 stage, medium missions have 2 and hard missions have 3. A new set appears at midnight.',
  'missions.rerollDebug': 'Reroll for testing',
  'missions.dailyHelpTooltip': 'How daily missions work',
  'missions.randomToday': 'Random today',
  'missions.tiles4x4': '4x4 Tiles',
  'missions.tiles5x5': '5x5 Tiles',
  'missions.tilePoints': 'Tile points',
  'missions.tilePointsTooltip': 'Tile point values',
  'missions.chooseBoard': 'Choose board',
  'missions.allStagesFinished': 'All stages finished',
  'mission.claimFailed': 'Could not claim the reward.',
  'mission.notReady': 'Mission is not ready yet.',
  'daily.easy': 'EASY',
  'daily.medium': 'MEDIUM',
  'daily.hard': 'HARD',
  'daily.daily': 'DAILY',
  'daily.fixed': 'FIXED',
  'reward.title': 'Daily reward',
  'reward.drawing': 'Drawing...',
  'reward.freeSpin': 'Free spin',
  'reward.adSpin': 'Spin for ad',
  'reward.usedToday': 'Used today',
  'reward.testSpin': 'Test spin',
  'reward.resetMidnight': 'Resets at midnight',
  'reward.chances': 'Chances',
  'reward.drawTooltip': 'Reward draw',
  'reward.spinShort': 'Spin',
  'reward.adShort': 'Ad',
  'reward.tomorrowShort': 'Tomorrow',
  'reward.comeBackTomorrow': 'Come back tomorrow for a new spin.',
  'reward.adConfirmTitle': 'Ad spin',
  'reward.adConfirmContent': 'Watch an ad to spin the wheel one more time.',
  'reward.prize.coins_20': '20 coins',
  'reward.prize.coins_30': '30 coins',
  'reward.prize.coins_40': '40 coins',
  'reward.prize.coins_50': '50 coins',
  'reward.prize.bomb_1': '1 bomb',
  'reward.prize.undo_1': '1 undo',
  'reward.prize.bomb_and_undo': 'Bomb + undo',
  'ads.notReady': 'Ad is not ready yet. Try again soon.',
  'game.initErrorTitle': 'Board Initialization Error',
  'game.initErrorContent':
      'Could not initialize the board.\nTry again from the main menu.',
  'game.loading': 'Loading Game',
  'game.loadingBoardError': 'Board loading error',
  'game.gameOver': 'Game Over!',
  'game.score': 'Score',
  'game.best': 'Best',
  'game.wins': 'Wins',
  'game.noMoves': 'No moves',
  'game.youWon': 'You won!',
  'game.winBanner': 'WIN',
  'game.newGameQuestion': 'New Game?',
  'game.newGameConfirm':
      'Are you sure you want to start a new game? The current save for this board will be replaced.',
  'game.unfinishedGameConfirm':
      'The current game is not finished. Are you sure you want to start a new one?',
  'game.emptyBombTile': 'You cannot use a bomb on an empty tile.',
  'game.undoBlockedByBomb': 'You cannot undo while bomb mode is active.',
  'game.noUndo': 'There is no move to undo.',
  'game.undoDone': 'Move undone. Undos:',
  'game.undoAdDone': 'Move undone for watching an ad.',
  'game.chooseTileToRemove': 'Choose a tile to remove.',
  'game.bombUsed': 'Bomb used.',
  'game.chooseMethod': 'Choose method',
  'game.inventory': 'Inventory',
  'game.ad': 'Ad',
  'game.or': 'or',
  'game.noInventory': 'None',
  'game.usePurchasedUndo': 'Use purchased undo',
  'game.noPurchasedUndos': 'No purchased undos',
  'game.undoForAd': 'Undo move for ad',
  'game.usePurchasedBomb': 'Use purchased bomb',
  'game.noPurchasedBombs': 'No purchased bombs',
  'game.bombForAd': 'Use bomb for ad',
  'game.cancelBombMode': 'Cancel bomb mode',
  'game.finishBombModeFirst':
      'Finish or cancel bomb mode before starting a new game.',
  'game.bombs': 'bombs',
  'game.undos': 'undos',
  'game.bombTooltip': 'Bomb',
  'game.undoTooltip': 'Undo',
  'game.limit': 'Limit',
  'mission.staged_score_all_boards_v1.title': 'TOTAL SCORE',
  'mission.staged_score_all_boards_v1.description':
      'Points collected from all boards.',
  'mission.watch_one_ad_v1.description': 'Watch 3 ads.',
  'mission.use_one_bomb_v1.description': 'Use 3 bombs.',
  'mission.use_one_undo_v1.description': 'Use 3 undos.',
  'mission.staged_score_3x3_v1.description': 'Collect points on 3x3 boards.',
  'mission.staged_wins_3x3_v1.description': 'Win on 3x3 Easy.',
  'mission.win_two_games_3x3_no_power_v1.description':
      'Win on 3x3 Easy without power-ups.',
  'mission.win_one_game_3x3_medium_v1.description': 'Win on 3x3 Medium.',
  'mission.win_one_game_3x3_medium_no_power_v1.description':
      'Win on 3x3 Medium without power-ups.',
  'mission.win_one_game_3x3_hard_v1.description': 'Win on 3x3 Hard.',
  'mission.win_one_game_3x3_hard_no_power_v1.description':
      'Win on 3x3 Hard without power-ups.',
  'mission.staged_score_4x4_v1.description': 'Collect points on 4x4.',
  'mission.staged_score_5x5_v1.description': 'Collect points on 5x5.',
  'mission.staged_tile_points_4x4_v1.description':
      'Earn tile points on the 4x4 board.',
  'mission.staged_tile_points_5x5_v1.description':
      'Earn tile points on the 5x5 board.',
};
