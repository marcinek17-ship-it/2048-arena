// Plik: lib/screens/main_menu_screen.dart - POPRAWIONY (zaktualizowana nawigacja do misji)

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../notifiers/player_points_notifier.dart';
import '../widgets/click_sound.dart';
import '../widgets/coin_icon.dart';
import '../widgets/how_to_play_dialog.dart';
import '../widgets/shop_banner_ad.dart';
import '../main.dart'; // Dla AppRoutes
import '../localization/app_localizations.dart';
import 'missions_screen.dart';
import 'shop_screen.dart';
import 'arena_collection_screen.dart';
import 'arena_match_screen.dart';
import '../services/arena_equipment.dart';
import '../widgets/arena_equipment_widgets.dart';

const _lobbySky = Color(0xFF5AD8FF);
const _lobbyGold = Color(0xFFFFC947);
const _lobbyNavy = Color(0xFF171B3A);
const _blueButtonAsset =
    'assets/ui/kenney_ui-pack (2)/PNG/Blue/Double/button_square_depth_gloss.png';
const _yellowButtonAsset =
    'assets/ui/kenney_ui-pack (2)/PNG/Yellow/Double/button_square_depth_gloss.png';
const _arenaLobbyBackgroundAsset = 'assets/ui/arena_lobby_background_v1.png';
const _arenaBottomHudAsset = 'assets/ui/arena_bottom_hud_v1.png';
const _arenaControlFrameAsset = 'assets/ui/arena_control_frame_v1.png';
const _arenaCoinFrameAsset = 'assets/ui/arena_coin_frame_v1.png';
const _crownIconAsset =
    'assets/ui/kenney_board-game-icons (1)/PNG/Double (128px)/crown_a.png';
const _cardsIconAsset =
    'assets/ui/kenney_board-game-icons (1)/PNG/Double (128px)/cards_stack.png';

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  static const _firstLaunchGuideSeenKey = 'first_launch_guide_seen_v1';

  bool _guideCheckStarted = false;
  late final PageController _pageController;
  int _currentTab = 2;
  final ArenaLoadout _loadout=ArenaLoadout();
  ArenaDifficulty _difficulty=ArenaDifficulty.normal;
  bool get _polish=>Localizations.localeOf(context).languageCode=='pl';
  String _tr(String pl,String en)=>_polish?pl:en;
  void _refreshDeck(){if(mounted)setState((){});}

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentTab);
    _loadout.addListener(_refreshDeck);
    _loadout.load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showFirstLaunchGuideIfNeeded();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _loadout.removeListener(_refreshDeck);
    _loadout.dispose();
    super.dispose();
  }

  Future<void> _showFirstLaunchGuideIfNeeded() async {
    if (_guideCheckStarted) return;
    _guideCheckStarted = true;

    final prefs = await SharedPreferences.getInstance();
    final guideSeen = prefs.getBool(_firstLaunchGuideSeenKey) ?? false;
    if (guideSeen || !mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const HowToPlayDialog(),
    );

    await prefs.setBool(_firstLaunchGuideSeenKey, true);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: _lobbyNavy,
        extendBody: true,
        body: PageView(
          controller: _pageController,
          onPageChanged: (index) => setState(() => _currentTab = index),
          children: [
            const SafeArea(child: ShopScreen(embedded: true)),
            ArenaCollectionScreen(loadout:_loadout,embedded:true),
            _buildPlayLobby(context),
            _buildOfflineLobby(context),
          ],
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_currentTab == 0) const ShopBannerAd(),
            _buildBottomNavigation(context),
          ],
        ),
      ),
    );
  }

  void _selectTab(int index) {
    if (index == _currentTab) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  Widget _buildBottomNavigation(BuildContext context) {
    return SafeArea(
      top: false,
      child: SizedBox(
        height: 96,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(_arenaBottomHudAsset, fit: BoxFit.fill),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 25, 22, 13),
              child: Row(
                children: [
                  _buildNavigationItem(
                    icon: Icons.shopping_bag_outlined,
                    tooltip: context.l10n.t('main.shop'),
                    selected: _currentTab == 0,
                    onTap: () => _selectTab(0),
                  ),
                  _buildNavigationItem(icon:Icons.style_outlined,tooltip:_tr('Kolekcja','Collection'),selected:_currentTab==1,onTap:()=>_selectTab(1)),
                  _buildNavigationItem(
                    icon: Icons.play_circle_fill_rounded,
                    iconAsset: _crownIconAsset,
                    tooltip: context.l10n.t('main.play'),
                    selected: _currentTab == 2,
                    onTap: () => _selectTab(2),
                  ),
                  _buildNavigationItem(
                    icon: Icons.grid_view_rounded,
                    iconAsset: _cardsIconAsset,
                    tooltip: context.l10n.t('main.offline'),
                    selected: _currentTab == 3,
                    onTap: () => _selectTab(3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigationItem({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    String? iconAsset,
    bool selected = false,
  }) {
    final foregroundColor = selected ? _lobbyGold : Colors.white70;
    return Expanded(
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: withClickSound(onTap),
            child: Center(
              child: Transform.translate(
                offset: selected ? const Offset(0, -5) : Offset.zero,
                child: iconAsset == null
                    ? Icon(
                        icon,
                        color: foregroundColor,
                        size: selected ? 32 : 27,
                      )
                    : Image.asset(
                        iconAsset,
                        width: selected ? 32 : 27,
                        height: selected ? 32 : 27,
                        color: foregroundColor,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLobbyTopControls(BuildContext context) {
    final playerPoints = context.watch<PlayerPointsNotifier>().points;
    return Row(
      children: [
        _buildArenaHudButton(
          icon: Icons.settings_outlined,
          tooltip: context.l10n.t('main.settings'),
          accent: _lobbySky,
          onTap: () => Navigator.of(context).pushNamed(AppRoutes.settings),
        ),
        const Spacer(),
        SizedBox(
          key: const Key('player_points_balance'),
          width: 118,
          height: 44,
          child: Stack(
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              Image.asset(_arenaCoinFrameAsset, fit: BoxFit.fill),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CoinIcon(size: 20),
                    const SizedBox(width: 5),
                    Text(
                      '$playerPoints',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildArenaHudButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    required Color accent,
  }) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Stack(
          fit: StackFit.expand,
          alignment: Alignment.center,
          children: [
            Image.asset(_arenaControlFrameAsset, fit: BoxFit.fill),
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: withClickSound(onTap),
                child: Center(child: Icon(icon, color: accent, size: 23)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayLobby(BuildContext context) {
    return Stack(fit:StackFit.expand,children:[
      Image.asset(_arenaLobbyBackgroundAsset,fit:BoxFit.cover),
      const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,
        colors:[Color(0x10090c26),Color(0x00090c26),Color(0xa0111429),Color(0xe9121025)],stops:[0,.35,.72,1]))),
      SafeArea(child:LayoutBuilder(builder:(context,c){
        return Padding(padding:const EdgeInsets.fromLTRB(13,64,13,105),child:Align(alignment:Alignment.bottomCenter,
          child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:470),child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
            Text(_tr('ARENA','ARENA'),style:const TextStyle(color:Color(0xffffe5b4),fontWeight:FontWeight.w900,fontSize:32,letterSpacing:4,shadows:[Shadow(color:Colors.black,blurRadius:8)])),
            const SizedBox(height:9),
            ArenaPanel(padding:const EdgeInsets.fromLTRB(12,9,12,9),child:Column(children:[
              InkWell(onTap:_selectMode,borderRadius:BorderRadius.circular(9),child:Row(children:[
                Image.asset(_crownIconAsset,width:34,height:34,color:arenaGold),
                const SizedBox(width:10),
                Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  const Text('CLASSIC',style:TextStyle(color:arenaGold,fontSize:21,fontWeight:FontWeight.w900,letterSpacing:1)),
                  Text(_tr('7×7 • 10 rund • trening','7×7 • 10 rounds • practice'),style:const TextStyle(color:Colors.white70,fontSize:11)),
                ])),
                const Icon(Icons.keyboard_arrow_down,color:arenaGold,size:28),
              ])),
              const Divider(height:18,color:Color(0x668d754f)),
              Row(children:[
                Expanded(child:Text('${_tr('ZESTAW','DECK')} ${_loadout.active+1}',style:const TextStyle(color:Colors.white70,fontWeight:FontWeight.w800,fontSize:11))),
                InkWell(onTap:()=>_selectTab(1),child:Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Text(_tr('Zmień  ›','Change  ›'),style:const TextStyle(color:arenaGold,fontSize:12,fontWeight:FontWeight.bold)))),
              ]),
              ArenaDeckPreview(deck:_loadout.deck,polish:_polish,height:65),
            ])),
            const SizedBox(height:12),
            ArenaButton(label:_tr('GRAJ','PLAY'),gold:true,icon:Icons.play_arrow_rounded,height:56,onTap:_ready),
            const SizedBox(height:5),
            Text(_tr('Mecz testowy przeciwko botowi','Practice match against a bot'),style:const TextStyle(color:Colors.white70,fontSize:11)),
          ]))))); 
      })),
      Positioned(top:MediaQuery.paddingOf(context).top+9,left:12,right:12,child:_buildLobbyTopControls(context)),
    ]);
  }

  Future<void> _selectMode() async {
    await showDialog<void>(context:context,builder:(ctx)=>Dialog(backgroundColor:Colors.transparent,
      child:ArenaPanel(child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text(_tr('WYBIERZ TRYB','CHOOSE MODE'),style:const TextStyle(color:arenaGold,fontSize:19,fontWeight:FontWeight.w900)),
        const SizedBox(height:12),
        ArenaButton(label:'Classic',gold:true,icon:Icons.check_circle_outline,onTap:()=>Navigator.pop(ctx)),
        const SizedBox(height:7),
        for(final mode in ['Obstacles','Special Tiles','Frozen','Chaos'])
          Padding(padding:const EdgeInsets.only(bottom:6),child:ArenaButton(label:'$mode · ${_tr('wkrótce','soon')}',icon:Icons.lock_outline,onTap:null)),
        ArenaButton(label:_tr('Wróć','Back'),onTap:()=>Navigator.pop(ctx)),
      ]))));
  }
  Future<void> _ready() async {
    final ready=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(context,update)=>Dialog(
      backgroundColor:Colors.transparent,child:ArenaPanel(child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text(_tr('TWÓJ ZESTAW','YOUR DECK'),style:const TextStyle(color:arenaGold,fontSize:20,fontWeight:FontWeight.w900)),
        const SizedBox(height:10),
        Row(children:[for(var i=0;i<3;i++) Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:2),child:ArenaButton(
          label:'${i+1}',gold:_loadout.active==i,onTap:(){_loadout.select(i);update((){});}))) ]),
        const SizedBox(height:8),
        ArenaDeckPreview(deck:_loadout.deck,polish:_polish,height:82),
        const Divider(color:Color(0x668d754f),height:22),
        Text(_tr('POZIOM BOTA','BOT DIFFICULTY'),style:const TextStyle(color:arenaGold,fontWeight:FontWeight.bold,fontSize:12)),
        const SizedBox(height:7),
        for(final d in ArenaDifficulty.values)
          Padding(padding:const EdgeInsets.only(bottom:5),child:ArenaButton(label:switch(d){
            ArenaDifficulty.easy=>_tr('Łatwy','Easy'),
            ArenaDifficulty.normal=>_tr('Normalny','Normal'),
            ArenaDifficulty.hard=>_tr('Trudny','Hard'),
          },gold:_difficulty==d,onTap:()=>update(()=>_difficulty=d))),
        const SizedBox(height:10),
        ArenaButton(label:_tr('GOTOWY','READY'),gold:true,height:52,icon:Icons.play_arrow,onTap:()=>Navigator.pop(ctx,true)),
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(_tr('Anuluj','Cancel'),style:const TextStyle(color:Colors.white70))),
      ]))))));
    if(ready!=true||!mounted)return;
    await Navigator.of(context).push(MaterialPageRoute(builder:(_)=>ArenaMatchScreen(deck:_loadout.deck,difficulty:_difficulty)));
  }

  Widget _buildOfflineLobby(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(_arenaLobbyBackgroundAsset, fit: BoxFit.cover),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0x4422140A), Color(0x66171329)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + 9,
          left: 12,
          right: 12,
          child: _buildLobbyTopControls(context),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 72),
            child: _buildModeButton(
              buttonAsset: _blueButtonAsset,
              iconAsset: _cardsIconAsset,
              title: context.l10n.t('main.offline'),
              onPressed: () =>
                  Navigator.of(context).pushNamed(AppRoutes.selectBoard),
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + 76,
          right: 18,
          child: _buildOfflineMissionsButton(context),
        ),
      ],
    );
  }

  Widget _buildOfflineMissionsButton(BuildContext context) {
    return Tooltip(
      message: context.l10n.t('main.missions'),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: withClickSound(() => _showOfflineMissions(context)),
          child: Ink(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xDE2C1A58),
              border: Border.all(color: _lobbyGold, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.28),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: const Icon(
              Icons.assignment_turned_in_rounded,
              color: Colors.white,
              size: 29,
            ),
          ),
        ),
      ),
    );
  }

  void _showOfflineMissions(BuildContext context) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: context.l10n.t('main.missions'),
      barrierColor: Colors.black.withValues(alpha: 0.52),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return SafeArea(
          minimum: const EdgeInsets.all(14),
          child: Center(
            child: FractionallySizedBox(
              widthFactor: 0.94,
              heightFactor: 0.86,
              child: _OfflineMissionsPanel(
                onClose: () => Navigator.of(dialogContext).pop(),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  Widget _buildModeButton({
    required String buttonAsset,
    required String iconAsset,
    required String title,
    required VoidCallback onPressed,
  }) {
    return AspectRatio(
      aspectRatio: 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: withClickSound(onPressed),
          child: Stack(
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              Image.asset(buttonAsset, fit: BoxFit.fill),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(iconAsset, width: 42, height: 42),
                    const SizedBox(height: 8),
                    Text(
                      title.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w900,
                        shadows: [Shadow(color: Colors.black45, blurRadius: 2)],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfflineMissionsPanel extends StatelessWidget {
  final VoidCallback onClose;

  const _OfflineMissionsPanel({required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xF7091022),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: _lobbyGold.withValues(alpha: 0.78)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.48),
              blurRadius: 30,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 13, 8, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.assignment_turned_in_rounded,
                    color: _lobbyGold,
                    size: 25,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      context.l10n.t('missions.title').toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip:
                        MaterialLocalizations.of(context).closeButtonTooltip,
                    onPressed: withClickSound(onClose),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
            const Expanded(
              child: ClipRRect(
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(24)),
                child: MissionsScreen(embedded: true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
