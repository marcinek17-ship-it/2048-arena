import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';

import 'config/ad_config.dart';
import 'localization/app_localizations.dart';
import 'notifiers/background_theme_notifier.dart';
import 'notifiers/player_points_notifier.dart';
import 'notifiers/power_up_inventory_notifier.dart';
import 'screens/game_2048_screen.dart';
import 'screens/arena_match_screen.dart';
import 'screens/main_menu_screen.dart';
import 'screens/missions_screen.dart';
import 'screens/select_board_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/shop_screen.dart';
import 'services/ad_consent_manager.dart';
import 'services/ad_manager.dart';
import 'services/game_logic_manager.dart';
import 'services/mission_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final adManager = AdManager();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => PlayerPointsNotifier()),
        ChangeNotifierProvider(create: (context) => PowerUpInventoryNotifier()),
        ChangeNotifierProvider(create: (context) => BackgroundThemeNotifier()),
        ChangeNotifierProvider(create: (context) => MissionManager()),
        Provider<AdManager>(create: (context) => adManager),
        ChangeNotifierProvider(
          create: (context) => GameLogicManager(
            Provider.of<MissionManager>(context, listen: false),
            Provider.of<AdManager>(context, listen: false),
          ),
        ),
      ],
      child: const MyAppRoot(),
    ),
  );
}

class MyAppRoot extends StatefulWidget {
  const MyAppRoot({super.key});

  @override
  State<MyAppRoot> createState() => _MyAppRootState();
}

class _MyAppRootState extends State<MyAppRoot> {
  bool _adsBootstrapStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_initializeAdsAfterConsent());
    });
  }

  Future<void> _initializeAdsAfterConsent() async {
    if (_adsBootstrapStarted || !AdsConfig.adsEnabled) return;
    _adsBootstrapStarted = true;

    final canRequestAds = await AdConsentManager.gatherConsent();
    if (!canRequestAds) return;

    await MobileAds.instance.initialize();
    if (!mounted) return;
    await context.read<AdManager>().startLoadingAdsAfterConsent();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BackgroundThemeNotifier>(
      builder: (context, backgroundTheme, child) {
        return MaterialApp(
          title: '2048 Fusion',
          supportedLocales: AppLocalizations.supportedLocales,
          localeResolutionCallback: AppLocalizations.resolveLocale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
            primarySwatch: Colors.teal,
            scaffoldBackgroundColor: backgroundTheme.scaffoldColor,
            appBarTheme: AppBarTheme(
              backgroundColor: Colors.teal[700],
              foregroundColor: Colors.white,
              elevation: 4.0,
              titleTextStyle: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber[700],
                foregroundColor: Colors.black87,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            dialogTheme: DialogThemeData(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.0),
              ),
              backgroundColor: Colors.white,
              titleTextStyle: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.teal,
              ),
              contentTextStyle: const TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            cardTheme: CardThemeData(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.0),
              ),
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            ),
            visualDensity: VisualDensity.adaptivePlatformDensity,
          ),
          debugShowCheckedModeBanner: false,
          initialRoute: AppRoutes.mainMenu,
          onGenerateRoute: (settings) {
            WidgetBuilder builder;
            switch (settings.name) {
              case AppRoutes.mainMenu:
                builder = (BuildContext _) => const MainMenuScreen();
                break;
              case AppRoutes.selectBoard:
                builder = (BuildContext _) => const SelectBoardScreen();
                break;
              case AppRoutes.game:
                final arguments = settings.arguments;
                ThreeByThreeDifficulty threeByThreeDifficulty =
                    ThreeByThreeDifficulty.easy;
                int boardSize = 4;

                if (arguments is int) {
                  boardSize = arguments > 0 ? arguments : 4;
                } else if (arguments is Map<String, dynamic> &&
                    arguments.containsKey('boardSize')) {
                  final sizeFromArgs = arguments['boardSize'] as int?;
                  boardSize = (sizeFromArgs != null && sizeFromArgs > 0)
                      ? sizeFromArgs
                      : 4;
                  threeByThreeDifficulty = ThreeByThreeDifficulty.fromValue(
                    arguments['threeByThreeDifficulty'],
                  );
                }

                builder = (BuildContext context) => Game2048(
                      key: ValueKey(
                        'game_screen_${boardSize}_${threeByThreeDifficulty.storageKey}',
                      ),
                      boardSize: boardSize,
                      threeByThreeDifficulty: threeByThreeDifficulty,
                    );
                break;
              case AppRoutes.arena:
                builder = (BuildContext _) => const ArenaMatchScreen();
                break;
              case AppRoutes.settings:
                builder = (BuildContext _) => const SettingsScreen();
                break;
              case AppRoutes.selectMissionCategory:
                builder = (BuildContext _) => const MissionsScreen();
                break;
              case AppRoutes.shop:
                builder = (BuildContext _) => const ShopScreen();
                break;
              default:
                builder = (BuildContext _) => Scaffold(
                      appBar:
                          AppBar(title: Text(context.l10n.t('error.title'))),
                      body: Center(
                        child: Text(
                          '${context.l10n.t('error.routeNotFound')}: ${settings.name}',
                        ),
                      ),
                    );
            }
            return MaterialPageRoute(builder: builder, settings: settings);
          },
        );
      },
    );
  }
}

class AppRoutes {
  static const String mainMenu = '/';
  static const String selectBoard = '/select_board';
  static const String game = '/game';
  static const String arena = '/arena';
  static const String settings = '/settings';
  static const String selectMissionCategory = '/select_mission_category';
  static const String shop = '/shop';
}
