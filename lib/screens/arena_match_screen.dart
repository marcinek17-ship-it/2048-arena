import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/arena_match.dart';
import '../services/sound_effects.dart';
import '../widgets/arena_board.dart';
import '../widgets/arena_equipment_widgets.dart';

const _neonCyan = Color(0xFF38D9FF);
const _botOrange = Color(0xFFFFB454);
const _arenaMatchHudAsset = 'assets/ui/arena_match_hud_v2.png';
const _arenaDigitAssetDirectory = 'assets/ui/arena_digits';

class ArenaMatchScreen extends StatefulWidget {
  const ArenaMatchScreen({super.key, this.deck, this.difficulty=ArenaDifficulty.normal, this.humanStarts});
  final ArenaDeck? deck;
  final ArenaDifficulty difficulty;
  final bool? humanStarts;
  @override
  State<ArenaMatchScreen> createState()=>_ArenaMatchScreenState();
}

class _ArenaMatchScreenState extends State<ArenaMatchScreen> {
  late final ArenaMatch match;
  final FocusNode focus=FocusNode();
  Timer? timer,botTimer,transitionTimer,actionTimer;
  DateTime? deadline;
  int seconds=30, effectId=0;
  bool transitioning=true, exiting=false, allowPop=false, resultShown=false;
  ArenaItem? selected, effectItem;
  List<int> targets=[],effectCells=[];
  int effectPoints=0, effectEnergy=0;
  int turnId=0;
  bool busy=false, finishAfterAction=false;
  ArenaBoardPlayback? playback;
  int boardRevision=0,turnSpawnMs=0;
  int get turnIntroTotalMs=>turnIntroMs+turnSpawnMs;
  String? effectDirection;
  bool effectHuman=true;
  int actionMs=0;
  int? effectFocus;
  static const turnIntroMs=1500;
  static const botDelayMs=2050;
  bool get polish=>Localizations.localeOf(context).languageCode=='pl';
  String tr(String pl,String en)=>polish?pl:en;
  bool get inputAllowed=>match.isHumanTurn&&!match.matchFinished&&!transitioning&&!busy&&!finishAfterAction&&!exiting&&seconds>0;

  @override
  void initState(){
    super.initState();
    final random=math.Random();
    match=ArenaMatch(humanStarts:widget.humanStarts??random.nextBool(),playerDeck:widget.deck,
      botDeck:ArenaDeck.preset(random.nextInt(3)),difficulty:widget.difficulty);
    WidgetsBinding.instance.addPostFrameCallback((_) {if(mounted) startTurn();});
  }

  @override
  void dispose(){
    timer?.cancel();botTimer?.cancel();transitionTimer?.cancel();actionTimer?.cancel();focus.dispose();super.dispose();
  }

  void clearSelection(){selected=null;targets=[];}
  void startTurn(){
    timer?.cancel();botTimer?.cancel();transitionTimer?.cancel();actionTimer?.cancel();
    final id=++turnId;
    setState((){
      clearSelection();resetEffect();busy=false;finishAfterAction=false;seconds=30;transitioning=true;deadline=null;
      final spawns=List<int>.of(match.lastTurnSpawns);
      turnSpawnMs=spawns.isEmpty?0:id==1?1000:math.min(600,180+spawns.length*32);
      if(spawns.isNotEmpty){
        final after=copyBoard(),before=copyBoard();
        for(final cell in spawns){before[cell~/7][cell%7]=0;}
        playback=ArenaBoardPlayback(kind:ArenaPlaybackKind.refill,before:before,after:after,durationMs:turnSpawnMs,spawned:spawns);
        boardRevision++;
      }
    });
    transitionTimer=Timer(Duration(milliseconds:turnIntroTotalMs),(){
      if(!mounted||id!=turnId||match.matchFinished) return;
      setState((){transitioning=false;playback=null;deadline=DateTime.now().add(const Duration(seconds:30));});
      timer=Timer.periodic(const Duration(milliseconds:100),(_){
        if(!mounted||id!=turnId||match.matchFinished) return;
        final left=math.max(0,(deadline!.difference(DateTime.now()).inMilliseconds/1000).ceil());
        if(left!=seconds) setState(()=>seconds=left);
        if(left==0) requestEndTurn();
      });
      if(!match.isHumanTurn) scheduleBot();
    });
  }

  bool timeValid(){
    if(transitioning||busy||finishAfterAction||match.matchFinished) return false;
    if(deadline==null||!DateTime.now().isBefore(deadline!)){requestEndTurn();return false;}
    return true;
  }

  void resetEffect(){
    effectItem=null;effectCells=[];effectPoints=0;effectEnergy=0;effectDirection=null;
    playback=null;actionMs=0;effectFocus=null;
  }

  void requestEndTurn(){
    if(match.matchFinished||transitioning)return;
    timer?.cancel();botTimer?.cancel();
    if(busy){setState(()=>finishAfterAction=true);return;}
    endTurn();
  }

  void endTurn(){
    if(match.matchFinished||transitioning) return;
    timer?.cancel();botTimer?.cancel();transitionTimer?.cancel();actionTimer?.cancel();
    setState((){clearSelection();resetEffect();busy=false;finishAfterAction=false;match.endTurn();});
    if(match.matchFinished){showResult();}else{startTurn();}
  }

  void holdAction(int milliseconds,{bool last=false}){
    actionTimer?.cancel();
    final id=turnId;
    setState((){busy=true;actionMs=milliseconds;if(last)finishAfterAction=true;});
    if(last){timer?.cancel();botTimer?.cancel();}
    actionTimer=Timer(Duration(milliseconds:milliseconds),(){
      if(!mounted||id!=turnId||match.matchFinished||allowPop)return;
      if(finishAfterAction){endTurn();return;}
      setState((){busy=false;resetEffect();});
    });
  }

  void scheduleBot(){
    botTimer?.cancel();
    final id=turnId;
    botTimer=Timer(const Duration(milliseconds:botDelayMs),(){
      if(!mounted||id!=turnId||match.isHumanTurn||allowPop) return;
      if(busy){scheduleBot();return;}
      if(!timeValid())return;
      final action=match.botEquipmentAction();
      if(action!=null && _activateEquipment(action.item,action.cells)){
        scheduleBot();return;
      }
      final direction=match.bestBotMove();
      if(direction==null){requestEndTurn();return;}
      swipe(direction,bot:true);
      if(!match.isHumanTurn&&!match.matchFinished&&!finishAfterAction&&id==turnId) scheduleBot();
    });
  }

  List<List<int>> copyBoard()=>match.board.map((r)=>List<int>.of(r)).toList();

  void swipe(String direction,{bool bot=false}){
    if(match.isHumanTurn==bot||transitioning||selected!=null||(!bot&&exiting)||!timeValid()) return;
    final before=copyBoard();
    final beforeEnergy=match.activeEnergy;
    final result=match.move(direction);
    if(!result.moved) return;
    setState((){
      resetEffect();effectHuman=!bot;effectDirection=direction;
      playback=ArenaBoardPlayback(kind:ArenaPlaybackKind.swipe,before:before,after:copyBoard(),
        durationMs:bot?380:330,slideMs:bot?190:155,motions:result.motions,
        spawned:[if(result.spawnedCell!=null)result.spawnedCell!]);
      boardRevision++;
      effectPoints=result.scoreDelta;effectEnergy=match.activeEnergy-beforeEnergy;effectId++;
    });
    if(result.merges>0) unawaited(SoundEffects.playCollect());
    holdAction(bot?850:370,last:match.movesRemaining==0);
  }

  bool _activateEquipment(ArenaItem item,List<int> cells){
    if(!timeValid()) return false;
    final beforeScore=match.activeScore;
    final beforeEarned=match.earnedEnergy[match.activeParticipant]!;
    final beforeBoard=copyBoard();
    if(!match.activate(item,cells:cells)) return false;
    setState((){
      resetEffect();effectHuman=match.isHumanTurn;effectItem=item;effectCells=List.of(cells);effectFocus=cells.isEmpty?null:cells.first;
      if(item==ArenaItem.explosion&&cells.isNotEmpty){
        final c=cells.first;
        effectCells=List.generate(49,(i)=>i).where((i)=>(i~/7-c~/7).abs()<=1&&(i%7-c%7).abs()<=1).toList();
      }
      final transfers=<({int from,int to})>[];
      if(item==ArenaItem.swap){transfers.addAll([(from:cells[0],to:cells[1]),(from:cells[1],to:cells[0])]);}
      if(item==ArenaItem.relocate){transfers.add((from:cells[0],to:cells[1]));}
      if(item==ArenaItem.fusion){for(var i=0;i<4;i+=2){transfers.add((from:cells[i],to:cells[i+1]));transfers.add((from:cells[i+1],to:cells[i+1]));}}
      final after=copyBoard();
      playback=ArenaBoardPlayback(kind:ArenaPlaybackKind.equipment,before:beforeBoard,after:after,
        durationMs:1200,slideMs:420,contactMs:720,
        motions:[for(final transfer in transfers)ArenaTileMotion(transfer.from,transfer.to,beforeBoard[transfer.from~/7][transfer.from%7])],
        spawned:[for(var c=0;c<49;c++)if(beforeBoard[c~/7][c%7]==0&&after[c~/7][c%7]>0&&!transfers.any((m)=>m.to==c))c]);
      boardRevision++;
      effectPoints=match.activeScore-beforeScore;effectEnergy=match.earnedEnergy[match.activeParticipant]!-beforeEarned;effectId++;clearSelection();
    });
    unawaited(item==ArenaItem.explosion||item==ArenaItem.hammer?SoundEffects.playBomb():SoundEffects.playCollect());
    holdAction(1900);
    return true;
  }

  void choose(ArenaItem item){
    if(!inputAllowed||!timeValid()||!match.available(item))return;
    if(selected==item){setState(clearSelection);return;}
    if(item.targetCount==0){_activateEquipment(item,[]);return;}
    setState((){clearSelection();selected=item;});
  }

  void tapTile(int r,int c){
    final item=selected;
    if(item==null||!inputAllowed||!timeValid())return;
    final cell=r*7+c;
    if(targets.contains(cell)){setState((){final i=targets.indexOf(cell);targets.removeRange(i,targets.length);});return;}
    if(!match.validTarget(item,targets,cell))return;
    setState(()=>targets.add(cell));
    if(targets.length==item.targetCount){
      final applied=_activateEquipment(item,List.of(targets));
      if(!applied&&mounted)setState(clearSelection);
    }
  }

  Future<void> confirmExit() async{
    if(exiting||allowPop)return;
    if(match.matchFinished){leave();return;}
    setState(()=>exiting=true);
    final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(tr('Poddać mecz?','Forfeit match?')),
      content:Text(tr('Czas nadal płynie.','The clock keeps running.')),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Wróć','Return'))),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Poddaj','Forfeit')))]));
    if(!mounted)return;
    setState(()=>exiting=false);
    if(yes==true&&!match.matchFinished){
      timer?.cancel();botTimer?.cancel();transitionTimer?.cancel();actionTimer?.cancel();
      setState(()=>match.forfeit(ArenaParticipant.player));leave();
    }else if(match.matchFinished){showResult();}
  }

  void leave(){
    timer?.cancel();botTimer?.cancel();transitionTimer?.cancel();actionTimer?.cancel();
    if(!mounted||allowPop)return;
    setState(()=>allowPop=true);
    WidgetsBinding.instance.addPostFrameCallback((_) {if(mounted)Navigator.of(context).pop();});
  }

  Future<void> showResult() async{
    if(!mounted||exiting||resultShown)return;
    resultShown=true;
    final won=match.forfeitedBy==ArenaParticipant.bot||(match.forfeitedBy==null&&match.playerScore>match.botScore);
    unawaited(won?SoundEffects.playArenaWin():SoundEffects.playArenaLose());
    await showDialog<void>(context:context,barrierDismissible:false,builder:(ctx)=>AlertDialog(
      title:Text(won?tr('Wygrywasz!','You win!'):tr('Bot wygrywa','Bot wins')),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text('${match.playerScore} : ${match.botScore}',style:const TextStyle(fontSize:26,fontWeight:FontWeight.w900)),
        const SizedBox(height:12),
        Row(children:[const Spacer(flex:3),Expanded(child:Text(tr('Ty','You'),textAlign:TextAlign.center)),const Expanded(child:Text('Bot',textAlign:TextAlign.center))]),
        resultStat(tr('Energia zdobyta','Energy earned'),match.earnedEnergy),
        resultStat(tr('W tym bonusowa','Milestone bonus'),match.milestoneEnergy),
        resultStat(tr('Energia wydana','Energy spent'),match.spentEnergy),
        resultStat(tr('Moce użyte','Abilities used'),match.abilitiesUsed),
        resultStat(tr('Powery użyte','Powers used'),{for(final p in ArenaParticipant.values)p:match.usedPowers[p]!.length}),
      ])),
      actions:[FilledButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Wróć do Areny','Return to Arena')))]));
    if(mounted)leave();
  }

  Widget resultStat(String label,Map<ArenaParticipant,int> values)=>Padding(
    padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[
      Expanded(flex:3,child:Text(label,style:const TextStyle(fontSize:12))),
      Expanded(child:Text('${values[ArenaParticipant.player]}',textAlign:TextAlign.center)),
      Expanded(child:Text('${values[ArenaParticipant.bot]}',textAlign:TextAlign.center)),
    ]));

  Widget _buildArenaHud(ArenaMatch match) {
    final isHuman = match.isHumanTurn;
    final accent = isHuman ? _neonCyan : _botOrange;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Coordinates are measured on the 2100 × 749 HUD artwork.
          final scale = constraints.maxWidth / 2100;
          final artHeight = 749 * scale;
          Widget slot(Rect bounds, Widget child) {
            return Positioned.fromRect(
              rect: Rect.fromLTWH(
                bounds.left * scale,
                bounds.top * scale,
                bounds.width * scale,
                bounds.height * scale,
              ),
              child: Center(
                child: FittedBox(fit: BoxFit.scaleDown, child: child),
              ),
            );
          }

          return SizedBox(
            width: constraints.maxWidth,
            height: artHeight,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: artHeight,
                  child: Image.asset(_arenaMatchHudAsset, fit: BoxFit.fill),
                ),
                Positioned.fromRect(
                  rect: Rect.fromCircle(
                    center: Offset(229 * scale, 269 * scale),
                    radius: 148 * scale,
                  ),
                  child: _buildHudProfile(
                    color: _neonCyan,
                    icon: Icons.person_rounded,
                    active: isHuman,
                  ),
                ),
                Positioned.fromRect(
                  rect: Rect.fromCircle(
                    center: Offset(1871 * scale, 269 * scale),
                    radius: 148 * scale,
                  ),
                  child: _buildHudProfile(
                    color: _botOrange,
                    icon: Icons.smart_toy_rounded,
                    active: !isHuman,
                  ),
                ),
                slot(const Rect.fromLTRB(457, 305, 710, 425),
                    _buildHudScore(match.playerScore, 'Twój wynik')),
                slot(const Rect.fromLTRB(1390, 305, 1643, 425),
                    _buildHudScore(match.botScore, 'Wynik bota')),
                slot(
                  const Rect.fromLTRB(495, 502, 820, 586),
                  match.overtime?Text('OT ${match.round-10}',style:const TextStyle(color:Colors.amber,fontWeight:FontWeight.bold)):_buildRoundDisplay(match.round, ArenaMatch.roundsPerMatch),
                ),
                slot(
                  const Rect.fromLTRB(865, 502, 1235, 586),
                  Semantics(
                    label: 'Pozostały czas: $seconds s',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.timer_outlined, color: accent, size: 12),
                        const SizedBox(width: 3),
                        _ArenaDigits(
                          value: seconds.toString(),
                          height: 18,
                        ),
                      ],
                    ),
                  ),
                ),
                slot(
                  const Rect.fromLTRB(1280, 502, 1605, 586),
                  Semantics(
                    label: 'Pozostałe ruchy: ${match.movesRemaining}',
                    child: match.movesRemaining>3?Text('${match.movesRemaining}',style:TextStyle(color:accent,fontSize:18,fontWeight:FontWeight.w900)):Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var index = 0;
                            index < ArenaMatch.movesPerTurn;
                            index++)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Icon(
                              index < match.movesRemaining
                                  ? Icons.circle
                                  : Icons.circle_outlined,
                              size: 11,
                              color: index < match.movesRemaining
                                  ? accent
                                  : Colors.white30,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHudProfile({
    required Color color,
    required IconData icon,
    required bool active,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: active ? color : color.withValues(alpha: 0.25),
          width: active ? 2.5 : 1,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.72),
                  blurRadius: 15,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Center(
        child: Icon(icon, color: color, size: 30),
      ),
    );
  }

  Widget _buildHudScore(int score, String label) {
    return Semantics(
      label: '$label: $score',
      child: _ArenaDigits(value: '$score', height: 25),
    );
  }

  Widget _buildRoundDisplay(int round, int totalRounds) {
    return Semantics(
      label: 'Runda $round z $totalRounds',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ArenaDigits(value: '$round', height: 18),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              '/',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          _ArenaDigits(value: '$totalRounds', height: 18),
        ],
      ),
    );
  }

  Widget miniProfile(ArenaParticipant p){
    final human=p==ArenaParticipant.player;
    final active=match.activeParticipant==p;
    final accent=human?_neonCyan:_botOrange;
    return Expanded(child:Container(
      padding:const EdgeInsets.symmetric(horizontal:3,vertical:2),
      decoration:BoxDecoration(color:const Color(0xb51b1632),borderRadius:BorderRadius.circular(9),
        border:Border.all(color:active?accent:const Color(0x806d587e))),
      child:Row(textDirection:human?TextDirection.ltr:TextDirection.rtl,children:[
        Expanded(flex:4,child:FittedBox(fit:BoxFit.scaleDown,child:ArenaEnergy(value:match.energy[p]!,accent:accent))),
        for(final item in match.deck(p).abilities)
          Expanded(flex:2,child:SizedBox(height:29,child:ArenaItemView(item:item,mini:true,polish:polish,enabled:match.energy[p]!>=item.cost))),
      ])));
  }

  Widget hud()=>Column(mainAxisSize:MainAxisSize.min,children:[
    _buildArenaHud(match),
    SizedBox(height:35,child:Row(children:[
      miniProfile(ArenaParticipant.player),
      SizedBox(width:32,child:IconButton(padding:EdgeInsets.zero,iconSize:19,tooltip:tr('Menu meczu','Match menu'),
        onPressed:confirmExit,icon:const Icon(Icons.arrow_back_rounded,color:Colors.white))),
      miniProfile(ArenaParticipant.bot),
    ])),
  ]);

  Widget powers(ArenaParticipant p)=>Expanded(child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
    for(final item in match.deck(p).powers)
      Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:2),child:SizedBox(height:50,
        child:ArenaItemView(item:item,polish:polish,used:match.usedPowers[p]!.contains(item),
          enabled:!match.usedPowers[p]!.contains(item),selected:selected==item&&p==ArenaParticipant.player,
          onTap:p==ArenaParticipant.player?()=>choose(item):null))))
  ]));

  Widget board(double size)=>SizedBox(width:size,height:size,child:Stack(fit:StackFit.expand,children:[
    ArenaBoard(key:const Key('arena-board-frame'),board:turnId==0?List.generate(7,(_)=>List.filled(7,0)):match.board,
      playback:playback,revision:boardRevision,inputEnabled:inputAllowed,selectionMode:selected!=null,
      onSwipe:swipe,onTileTap:tapTile,selected:targets.toSet(),
      valid:selected==null?null:List.generate(49,(i)=>i).where((i)=>match.validTarget(selected!,targets,i)).toSet()),
    if(busy&&actionMs>0) IgnorePointer(child:TweenAnimationBuilder<double>(
      key:ValueKey('effect-$effectId'),tween:Tween(begin:0,end:1),
      duration:Duration(milliseconds:actionMs),builder:(context,t,_)=>Stack(fit:StackFit.expand,children:[
        if(effectItem!=null||effectPoints>0||effectEnergy>0) CustomPaint(
          painter:_ArenaEffectPainter(effectItem!=null?((t-.18)/.82).clamp(0.0,1.0).toDouble():t,effectCells,effectItem,effectPoints,effectEnergy)),
        if(effectFocus!=null && effectItem!=null && t<.88 && (playback?.motions.isEmpty??true))
          Positioned(left:(effectFocus!%7+.5)*size/7-size/12,top:(effectFocus!~/7+.5)*size/7-size/12,
            width:size/6,height:size/6,child:Opacity(opacity:(t<.14?t/.14:t>.68?( .88-t)/.20:1.0).clamp(0.0,1.0).toDouble(),
              child:Transform.scale(scale:.7+math.sin(math.pi*t)*.6,
                child:Transform.rotate(angle:effectItem==ArenaItem.hammer?(-1.0+2.0*t):0,
                  child:ArenaAbilityArt(item:effectItem!))))),
        if(effectItem!=null) Align(alignment:const Alignment(0,-.7),child:Opacity(
          opacity:t<.08?(t/.08).clamp(0.0,1.0).toDouble():t>.87?((1-t)/.13).clamp(0.0,1.0).toDouble():1,
          child:ArenaPanel(active:effectHuman,padding:const EdgeInsets.symmetric(horizontal:12,vertical:6),child:Row(mainAxisSize:MainAxisSize.min,children:[
            SizedBox(width:48,height:48,child:ArenaAbilityArt(item:effectItem!)),
            const SizedBox(width:8),
            Flexible(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text('${effectHuman?tr('TY','YOU'):'BOT'} • ${effectItem!.isPower?tr('POWER','POWER'):tr('MOC','ABILITY')}',
                style:TextStyle(color:effectHuman?_neonCyan:_botOrange,fontSize:10,fontWeight:FontWeight.bold)),
              Text(effectItem!.label(polish),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:16,fontWeight:FontWeight.w900)),
            ])),
          ])))),
        if(effectDirection!=null&&!effectHuman) Align(alignment:const Alignment(0,-.8),child:Opacity(
          opacity:(1-t).clamp(0.0,1.0).toDouble(),child:Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:5),
            decoration:BoxDecoration(color:const Color(0xd91b1632),borderRadius:BorderRadius.circular(18),border:Border.all(color:_botOrange)),
            child:Row(mainAxisSize:MainAxisSize.min,children:[const Text('BOT',style:TextStyle(color:_botOrange,fontWeight:FontWeight.bold)),
              const SizedBox(width:7),Icon(switch(effectDirection!){'up'=>Icons.arrow_upward,'down'=>Icons.arrow_downward,'left'=>Icons.arrow_back,_=>Icons.arrow_forward},color:_botOrange,size:21)])))),
      ]))),
    if(transitioning) IgnorePointer(child:TweenAnimationBuilder<double>(
      key:ValueKey('turn-$turnId'),tween:Tween(begin:0.0,end:1.0),duration:Duration(milliseconds:turnIntroTotalMs),
      builder:(context,progress,_){
        final t=((progress*turnIntroTotalMs-turnSpawnMs)/turnIntroMs).clamp(0.0,1.0).toDouble();
        return Center(child:Opacity(
        opacity:math.min(1.0,math.min(t*8,(1-t)*8)).clamp(0.0,1.0).toDouble(),
        child:Transform.scale(scale:.92+math.min(t*3,1.0)*.08,child:Container(width:size*.91,padding:const EdgeInsets.symmetric(vertical:17,horizontal:8),
          decoration:BoxDecoration(gradient:LinearGradient(colors:[const Color(0xee151027),match.isHumanTurn?const Color(0xee204e67):const Color(0xee65452c),const Color(0xee151027)]),
            border:Border.symmetric(horizontal:BorderSide(color:match.isHumanTurn?_neonCyan:_botOrange,width:2))),
          child:Column(mainAxisSize:MainAxisSize.min,children:[
            if(match.overtime) Text(tr('DOGRYWKA','OVERTIME'),style:const TextStyle(color:Colors.amber,fontWeight:FontWeight.bold,fontSize:12)),
            FittedBox(child:Text(match.isHumanTurn?tr('TWOJA TURA','YOUR TURN'):tr('TURA BOTA','BOT TURN'),
              style:TextStyle(color:match.isHumanTurn?_neonCyan:_botOrange,fontSize:26,fontWeight:FontWeight.w900,letterSpacing:1.6))),
          ])))));
      })),
  ]));

  Widget instruction(){
    final item=selected;
    if(item==null)return Text(match.isHumanTurn?tr('TWOJA TURA','YOUR TURN'):tr('TURA BOTA','BOT TURN'),
      style:TextStyle(color:match.isHumanTurn?Colors.cyanAccent:Colors.orangeAccent,fontWeight:FontWeight.bold),textAlign:TextAlign.center);
    final hint=item==ArenaItem.reactor?(targets.isEmpty?tr('Reaktor: wybierz źródło','Reactor: choose source'):tr('Kopie ${targets.length-1}/4 • ${match.tile(targets.first)}','Copies ${targets.length-1}/4 • ${match.tile(targets.first)}')):'${item.label(polish)}: ${targets.length}/${item.targetCount}';
    return Row(children:[
      Expanded(child:Text(hint,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:12))),
      IconButton(visualDensity:VisualDensity.compact,tooltip:tr('Anuluj','Cancel'),onPressed:()=>setState(clearSelection),icon:const Icon(Icons.close,color:Colors.white))
    ]);
  }

  @override
  Widget build(BuildContext context)=>PopScope(canPop:allowPop,onPopInvokedWithResult:(didPop,_) {if(!didPop)confirmExit();},
    child:KeyboardListener(focusNode:focus,autofocus:true,onKeyEvent:(e){
      if(e is! KeyDownEvent)return;
      final d={LogicalKeyboardKey.arrowUp:'up',LogicalKeyboardKey.arrowDown:'down',LogicalKeyboardKey.arrowLeft:'left',LogicalKeyboardKey.arrowRight:'right'}[e.logicalKey];
      if(d!=null)swipe(d);
    },child:Scaffold(backgroundColor:const Color(0xff171228),body:Stack(fit:StackFit.expand,children:[
      Image.asset('assets/ui/arena_match_background_v1.png',fit:BoxFit.cover),
      const ColoredBox(color:Color(0x44090818)),
      SafeArea(child:LayoutBuilder(builder:(context,c){
        final width=math.min(c.maxWidth,620.0);
        final compact=c.maxHeight<650;
        return Center(child:SizedBox(width:width,child:Padding(padding:const EdgeInsets.symmetric(horizontal:5),child:Column(children:[
          hud(),
          SizedBox(height:compact?73:91,child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
            for(final item in match.deck(match.activeParticipant).abilities)
              Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:3,vertical:3),child:ArenaItemView(item:item,polish:polish,
                selected:selected==item,enabled:match.available(item),onTap:match.isHumanTurn?()=>choose(item):null)))
          ])),
          SizedBox(height:33,child:Center(child:FittedBox(fit:BoxFit.scaleDown,child:SizedBox(width:math.max(100.0,width-16),height:38,child:Center(child:instruction()))))),
          Expanded(child:LayoutBuilder(builder:(context,area)=>Center(child:board(math.min(area.maxWidth,area.maxHeight))))),
          SizedBox(height:60,child:Row(children:[
            powers(ArenaParticipant.player),
            SizedBox(width:52,child:Center(child:match.overcharges[match.activeParticipant]!>0?
              FittedBox(child:Text('+${match.overcharges[match.activeParticipant]!*50}%',style:const TextStyle(color:Colors.amber,fontWeight:FontWeight.bold))):
              const Icon(Icons.bolt,color:Colors.white38,size:17))),
            powers(ArenaParticipant.bot),
          ])),
        ]))));
      }))
    ]))));
}

class _ArenaEffectPainter extends CustomPainter{
  final double t;final List<int> cells;final ArenaItem? item;final int points,energy;
  _ArenaEffectPainter(this.t,this.cells,this.item,this.points,this.energy);
  @override
  void paint(Canvas canvas,Size size){
    if(t>=1)return;
    final color=switch(item){ArenaItem.explosion||ArenaItem.hammer=>Colors.orangeAccent,ArenaItem.reduce=>Colors.redAccent,ArenaItem.amplify=>Colors.greenAccent,ArenaItem.degrade=>Colors.redAccent,ArenaItem.overcharge=>Colors.amber,_=>Colors.cyanAccent};
    final paint=Paint()..color=color.withValues(alpha:(1-t)*.65)..style=PaintingStyle.stroke..strokeWidth=2.5;
    final step=size.width/7;
    for(final cell in cells){
      final center=Offset((cell%7+.5)*step,(cell~/7+.5)*step);
      canvas.drawCircle(center,step*(.2+t*.55),paint);
      for(var i=0;i<6;i++){
        final a=i*math.pi/3;
        final pos=center+Offset(math.cos(a),math.sin(a))*step*t*.65;
        canvas.drawCircle(pos,2.4*(1-t),Paint()..color=color.withValues(alpha:1-t));
      }
    }
    if(item==ArenaItem.overcharge)canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(3,3,size.width-6,size.height-6),const Radius.circular(12)),paint..color=Colors.amber.withValues(alpha:1-t));
    if(points>0||energy>0||item==ArenaItem.extraMove){
      final label=item==ArenaItem.extraMove?'+1':'+$points  ◆+$energy';
      final tp=TextPainter(text:TextSpan(text:label,style:TextStyle(color:Colors.white.withValues(alpha:1-t),fontSize:18,fontWeight:FontWeight.bold,shadows:const [Shadow(color:Colors.black,blurRadius:4)])),textDirection:TextDirection.ltr)..layout();
      tp.paint(canvas,Offset((size.width-tp.width)/2,size.height*.36-t*22));
    }
  }
  @override bool shouldRepaint(covariant _ArenaEffectPainter old)=>true;
}

class _ArenaDigits extends StatelessWidget {
  final String value;
  final double height;

  const _ArenaDigits({required this.value, required this.height});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final digit in value.split(''))
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 0.5),
            child: ClipRect(
              child: Align(
                widthFactor: digit == '1' ? 0.60 : 0.80,
                child: Image.asset(
                  '$_arenaDigitAssetDirectory/digit_$digit.png',
                  height: height,
                  width: height,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

