import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/arena_match.dart';
import '../services/sound_effects.dart';
import '../widgets/game_board_widget.dart';
import '../widgets/arena_equipment_widgets.dart';

const _neonCyan = Color(0xFF38D9FF);
const _botOrange = Color(0xFFFFB454);
const _arenaMatchHudAsset = 'assets/ui/arena_match_hud_v2.png';
const _arenaDigitAssetDirectory = 'assets/ui/arena_digits';
const _arenaBoardFrameAsset = 'assets/ui/arena_board_frame_a_v2.png';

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
  List<bool> increases=[];
  bool increase=true;
  int effectPoints=0, effectEnergy=0;
  int turnId=0;
  bool busy=false, finishAfterAction=false;
  List<_TileFlight> flights=[];
  List<List<int>>? motionBoard, effectBeforeBoard, motionResult;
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

  void clearSelection(){selected=null;targets=[];increases=[];increase=true;}
  void startTurn(){
    timer?.cancel();botTimer?.cancel();transitionTimer?.cancel();actionTimer?.cancel();
    final id=++turnId;
    setState((){clearSelection();resetEffect();busy=false;finishAfterAction=false;seconds=30;transitioning=true;deadline=null;});
    transitionTimer=Timer(const Duration(milliseconds:turnIntroMs),(){
      if(!mounted||id!=turnId||match.matchFinished) return;
      setState((){transitioning=false;deadline=DateTime.now().add(const Duration(seconds:30));});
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
    flights=[];motionBoard=null;motionResult=null;effectBeforeBoard=null;actionMs=0;effectFocus=null;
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
      if(action!=null && _activateEquipment(action.item,action.cells,action.increases)){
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
    final result=match.move(direction);
    if(!result.moved) return;
    setState((){
      resetEffect();effectHuman=!bot;effectDirection=direction;
      flights=_swipeFlights(before,direction);
      motionBoard=List.generate(7,(_)=>List.filled(7,0));
      motionResult=copyBoard();
      effectPoints=result.scoreDelta;effectEnergy=result.merges;effectId++;
    });
    if(result.merges>0) unawaited(SoundEffects.playCollect());
    holdAction(bot?850:470,last:match.movesRemaining==0);
  }

  bool _activateEquipment(ArenaItem item,List<int> cells,List<bool> inc){
    if(!timeValid()) return false;
    final beforeScore=match.activeScore;
    final beforeBoard=copyBoard();
    if(!match.activate(item,cells:cells,increases:inc)) return false;
    setState((){
      resetEffect();effectBeforeBoard=beforeBoard;effectHuman=match.isHumanTurn;effectItem=item;effectCells=List.of(cells);effectFocus=cells.isEmpty?null:cells.first;
      if(item==ArenaItem.explosion&&cells.isNotEmpty){
        final c=cells.first;
        effectCells=List.generate(49,(i)=>i).where((i)=>(i~/7-c~/7).abs()<=1&&(i%7-c%7).abs()<=1).toList();
      }
      final transfers=<({int from,int to})>[];
      if(item==ArenaItem.swap){transfers.addAll([(from:cells[0],to:cells[1]),(from:cells[1],to:cells[0])]);}
      if(item==ArenaItem.relocate){transfers.add((from:cells[0],to:cells[1]));}
      if(item==ArenaItem.fusion){for(var i=0;i<4;i+=2){transfers.add((from:cells[i],to:cells[i+1]));transfers.add((from:cells[i+1],to:cells[i+1]));}}
      if(transfers.isNotEmpty){
        motionResult=copyBoard();
        motionBoard=copyBoard();
        for(final transfer in transfers){
          final from=transfer.from,to=transfer.to;
          flights.add(_TileFlight(from,to,beforeBoard[from~/7][from%7]));
          motionBoard![to~/7][to%7]=0;
          motionBoard![from~/7][from%7]=0;
        }
      }
      effectPoints=match.activeScore-beforeScore;effectEnergy=0;effectId++;clearSelection();
    });
    unawaited(item==ArenaItem.explosion||item==ArenaItem.hammer?SoundEffects.playBomb():SoundEffects.playCollect());
    holdAction(1900);
    return true;
  }

  void choose(ArenaItem item){
    if(!inputAllowed||!timeValid()||!match.available(item))return;
    if(selected==item){setState(clearSelection);return;}
    if(item.targetCount==0){_activateEquipment(item,[],[]);return;}
    setState((){clearSelection();selected=item;});
  }

  void tapTile(int r,int c){
    final item=selected;
    if(item==null||!inputAllowed||!timeValid())return;
    final cell=r*7+c;
    if(targets.contains(cell)){setState((){final i=targets.indexOf(cell);targets.removeRange(i,targets.length);if(increases.length>i) increases.removeRange(i,increases.length);});return;}
    if(!match.validTarget(item,targets,cell,increase:increase))return;
    setState((){targets.add(cell);if(item==ArenaItem.transmutation) increases.add(increase);});
    if(targets.length==item.targetCount){
      final applied=_activateEquipment(item,List.of(targets),List.of(increases));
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
      content:Text('${match.playerScore} : ${match.botScore}'),
      actions:[FilledButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Wróć do Areny','Return to Arena')))]));
    if(mounted)leave();
  }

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

  Widget boardFace(List<List<int>> data,{Key? key})=>GameBoardWidget(key:key,board:data,boardSize:7,onSwipe:swipe,onTileTap:tapTile,
        isBombMode:selected!=null,neonStyle:true,fillAvailableSpace:true,arenaStyle:true,
        arenaSelected:targets.toSet(),arenaValid:selected==null?null:List.generate(49,(i)=>i).where((i)=>match.validTarget(selected!,targets,i,increase:increase)).toSet());

  Widget animatedBoard(){
    final base=motionBoard;
    final result=motionResult;
    final before=effectBeforeBoard;
    if(base!=null&&result!=null){
      final swipeMotion=effectDirection!=null;
      // Slide rapidly, then show the final merged number AT contact.
      // Keep that number visible during the settling phase, instead of waiting until the whole tween ends.
      final duration=swipeMotion?(effectHuman?350:460):1120;
      final contact=swipeMotion ? 0.55 : 0.72;
      final delay=swipeMotion?0.0:.32;
      final animatedCells=<int>{
        for(final f in flights) f.to,
        for(var c=0;c<49;c++) if(result[c~/7][c%7]!=0&&base[c~/7][c%7]!=result[c~/7][c%7])c,
      };
      final merges=<int>{};
      final counts=<int,int>{};
      for(final f in flights){counts[f.to]=(counts[f.to]??0)+1;}
      for(final entry in counts.entries){if(entry.value>1)merges.add(entry.key);}
      return TweenAnimationBuilder<double>(
        key:ValueKey('motion-$effectId'),tween:Tween(begin:0,end:1),
        duration:Duration(milliseconds:duration),
        builder:(context,t,_){
          if(t<delay&&before!=null)return boardFace(before,key:ValueKey('before-$effectId'));
          if(t>=1)return boardFace(result,key:ValueKey('final-$effectId'));
          if(t<contact){
            final progress=Curves.easeOutCubic.transform(((t-delay)/(contact-delay)).clamp(0.0,1.0).toDouble());
            return Stack(fit:StackFit.expand,children:[
              boardFace(base,key:ValueKey('moving-$effectId')),
              IgnorePointer(child:CustomPaint(painter:_TileFlightPainter(flights,progress))),
            ]);
          }
          final settle=((t-contact)/(1-contact)).clamp(0.0,1.0).toDouble();
          return Stack(fit:StackFit.expand,children:[
            boardFace(base,key:ValueKey('settle-$effectId')),
            IgnorePointer(child:CustomPaint(painter:_TileFlightPainter(
              [for(final c in animatedCells) if(result[c~/7][c%7]>0) _TileFlight(c,c,result[c~/7][c%7])],
              1.0,settle: settle,merged: merges,spawned: animatedCells.where((c)=>!counts.containsKey(c)).toSet()))),
          ]);
        });
    }
    if(before!=null&&effectItem!=null){
      // Give targeted non-transfer effects a short lead-in before applying their visible board change.
      return TweenAnimationBuilder<double>(key:ValueKey('cast-$effectId'),tween:Tween(begin:0,end:1),
        duration:const Duration(milliseconds:1200),builder:(context,t,_)=>boardFace(
          t<.40?before:match.board,key:ValueKey('cast-board-$effectId-${t>=.40}')));
    }
    return boardFace(match.board,key:ValueKey('stable-$effectId'));
  }

  Widget board(double size)=>SizedBox(width:size,height:size,child:Stack(fit:StackFit.expand,children:[
    const _ResponsiveArenaFrame(sideWidth:7,capHeight:9),
    Padding(padding:const EdgeInsets.all(8),child:ClipRRect(borderRadius:BorderRadius.circular(7),child:animatedBoard())),
    if(busy&&actionMs>0) IgnorePointer(child:TweenAnimationBuilder<double>(
      key:ValueKey('effect-$effectId'),tween:Tween(begin:0,end:1),
      duration:Duration(milliseconds:actionMs),builder:(context,t,_)=>Stack(fit:StackFit.expand,children:[
        if(effectItem!=null||effectPoints>0||effectEnergy>0) CustomPaint(
          painter:_ArenaEffectPainter(effectItem!=null?((t-.18)/.82).clamp(0.0,1.0).toDouble():t,effectCells,effectItem,effectPoints,effectEnergy)),
        if(effectFocus!=null && effectItem!=null && t<.88 && flights.isEmpty)
          Positioned(left:(effectFocus!%7+.5)*size/7-size/12,top:(effectFocus!~/7+.5)*size/7-size/12,
            width:size/6,height:size/6,child:Opacity(opacity:(t<.14?t/.14:t>.68?( .88-t)/.20:1.0).clamp(0.0,1.0).toDouble(),
              child:Transform.scale(scale:.7+math.sin(math.pi*t)*.6,
                child:Transform.rotate(angle:effectItem==ArenaItem.hammer?(-1.0+2.0*t):0,
                  child:Image.asset(effectItem!.asset,fit:BoxFit.contain))))),
        if(effectItem!=null) Align(alignment:const Alignment(0,-.7),child:Opacity(
          opacity:t<.08?(t/.08).clamp(0.0,1.0).toDouble():t>.87?((1-t)/.13).clamp(0.0,1.0).toDouble():1,
          child:ArenaPanel(active:effectHuman,padding:const EdgeInsets.symmetric(horizontal:12,vertical:6),child:Row(mainAxisSize:MainAxisSize.min,children:[
            Image.asset(effectItem!.asset,width:48,height:48),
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
      key:ValueKey('turn-$turnId'),tween:Tween(begin:0,end:1),duration:const Duration(milliseconds:turnIntroMs),
      builder:(context,t,_)=>Center(child:Opacity(
        opacity:math.min(1.0,math.min(t*8,(1-t)*8)).clamp(0.0,1.0).toDouble(),
        child:Transform.scale(scale:.92+math.min(t*3,1.0)*.08,child:Container(width:size*.91,padding:const EdgeInsets.symmetric(vertical:17,horizontal:8),
          decoration:BoxDecoration(gradient:LinearGradient(colors:[const Color(0xee151027),match.isHumanTurn?const Color(0xee204e67):const Color(0xee65452c),const Color(0xee151027)]),
            border:Border.symmetric(horizontal:BorderSide(color:match.isHumanTurn?_neonCyan:_botOrange,width:2))),
          child:Column(mainAxisSize:MainAxisSize.min,children:[
            if(match.overtime) Text(tr('DOGRYWKA','OVERTIME'),style:const TextStyle(color:Colors.amber,fontWeight:FontWeight.bold,fontSize:12)),
            FittedBox(child:Text(match.isHumanTurn?tr('TWOJA TURA','YOUR TURN'):tr('TURA BOTA','BOT TURN'),
              style:TextStyle(color:match.isHumanTurn?_neonCyan:_botOrange,fontSize:26,fontWeight:FontWeight.w900,letterSpacing:1.6))),
          ]))))))),
  ]));

  Widget instruction(){
    final item=selected;
    if(item==null)return Text(match.isHumanTurn?tr('TWOJA TURA','YOUR TURN'):tr('TURA BOTA','BOT TURN'),
      style:TextStyle(color:match.isHumanTurn?Colors.cyanAccent:Colors.orangeAccent,fontWeight:FontWeight.bold),textAlign:TextAlign.center);
    return Row(children:[
      Expanded(child:Text('${item.label(polish)}: ${targets.length}/${item.targetCount}',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:12))),
      if(item==ArenaItem.transmutation)...[
        IconButton(visualDensity:VisualDensity.compact,tooltip:tr('Podwój','Double'),onPressed:()=>setState(()=>increase=true),icon:Icon(Icons.arrow_upward,color:increase?Colors.greenAccent:Colors.white54)),
        IconButton(visualDensity:VisualDensity.compact,tooltip:tr('Podziel','Halve'),onPressed:()=>setState(()=>increase=false),icon:Icon(Icons.arrow_downward,color:!increase?Colors.redAccent:Colors.white54)),
      ],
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
    final color=switch(item){ArenaItem.explosion||ArenaItem.hammer=>Colors.orangeAccent,ArenaItem.reduce=>Colors.redAccent,ArenaItem.transmutation=>Colors.purpleAccent,ArenaItem.overcharge=>Colors.amber,_=>Colors.cyanAccent};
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

// Reuses the selected frame art with slim sides, leaving more room for tiles.
class _ResponsiveArenaFrame extends StatefulWidget {
  final double sideWidth;
  final double capHeight;

  const _ResponsiveArenaFrame({
    required this.sideWidth,
    required this.capHeight,
  });

  @override
  State<_ResponsiveArenaFrame> createState() => _ResponsiveArenaFrameState();
}

class _ResponsiveArenaFrameState extends State<_ResponsiveArenaFrame> {
  ImageStream? _imageStream;
  late final ImageStreamListener _listener = ImageStreamListener(_onImage);
  ui.Image? _image;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stream = const AssetImage(_arenaBoardFrameAsset)
        .resolve(createLocalImageConfiguration(context));
    if (_imageStream?.key == stream.key) return;
    _imageStream?.removeListener(_listener);
    _imageStream = stream;
    _image = null;
    stream.addListener(_listener);
  }

  void _onImage(ImageInfo info, bool synchronousCall) {
    if (!mounted) return;
    if (synchronousCall) {
      _image = info.image;
    } else {
      setState(() => _image = info.image);
    }
  }

  @override
  void dispose() {
    _imageStream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      key: const Key('arena-board-frame'),
      painter: _ArenaFramePainter(
        image: _image,
        sideWidth: widget.sideWidth,
        capHeight: widget.capHeight,
      ),
    );
  }
}

class _ArenaFramePainter extends CustomPainter {
  final ui.Image? image;
  final double sideWidth;
  final double capHeight;

  const _ArenaFramePainter({
    required this.image,
    required this.sideWidth,
    required this.capHeight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final art = image;
    if (art == null) return;
    const sourceEdge = 110.0;
    if (art.width <= 2 * sourceEdge || art.height <= 2 * sourceEdge) return;
    final sourceWidth = art.width.toDouble();
    final sourceHeight = art.height.toDouble();
    final paint = Paint()..filterQuality = FilterQuality.high;

    void draw(Rect source, Rect destination) {
      canvas.drawImageRect(art, source, destination, paint);
    }

    final middleSourceWidth = sourceWidth - 2 * sourceEdge;
    final middleSourceHeight = sourceHeight - 2 * sourceEdge;
    final middleWidth = size.width - 2 * capHeight;
    final middleHeight = size.height - 2 * capHeight;

    draw(const Rect.fromLTWH(0, 0, sourceEdge, sourceEdge),
        Rect.fromLTWH(0, 0, capHeight, capHeight));
    draw(Rect.fromLTWH(sourceEdge, 0, middleSourceWidth, sourceEdge),
        Rect.fromLTWH(capHeight, 0, middleWidth, capHeight));
    draw(Rect.fromLTWH(sourceWidth - sourceEdge, 0, sourceEdge, sourceEdge),
        Rect.fromLTWH(size.width - capHeight, 0, capHeight, capHeight));
    draw(Rect.fromLTWH(0, sourceEdge, sourceEdge, middleSourceHeight),
        Rect.fromLTWH(0, capHeight, sideWidth, middleHeight));
    draw(
        Rect.fromLTWH(sourceWidth - sourceEdge, sourceEdge, sourceEdge,
            middleSourceHeight),
        Rect.fromLTWH(
            size.width - sideWidth, capHeight, sideWidth, middleHeight));
    draw(Rect.fromLTWH(0, sourceHeight - sourceEdge, sourceEdge, sourceEdge),
        Rect.fromLTWH(0, size.height - capHeight, capHeight, capHeight));
    draw(
        Rect.fromLTWH(sourceEdge, sourceHeight - sourceEdge, middleSourceWidth,
            sourceEdge),
        Rect.fromLTWH(
            capHeight, size.height - capHeight, middleWidth, capHeight));
    draw(
        Rect.fromLTWH(sourceWidth - sourceEdge, sourceHeight - sourceEdge,
            sourceEdge, sourceEdge),
        Rect.fromLTWH(size.width - capHeight, size.height - capHeight,
            capHeight, capHeight));
  }

  @override
  bool shouldRepaint(_ArenaFramePainter oldDelegate) =>
      image != oldDelegate.image ||
      sideWidth != oldDelegate.sideWidth ||
      capHeight != oldDelegate.capHeight;
}

class _TileFlight{
  const _TileFlight(this.from,this.to,this.value);
  final int from,to,value;
}

/// Exact destinations follow the same compression and pairwise merging rule as the engine.
/// No random tiles are predicted; the final board is revealed after the motion.
List<_TileFlight> _swipeFlights(List<List<int>> before,String direction){
  final output=<_TileFlight>[];
  for(var line=0;line<7;line++){
    final indices=List.generate(7,(i)=>switch(direction){
      'left'=>line*7+i,'right'=>line*7+6-i,'up'=>i*7+line,_=>(6-i)*7+line,
    });
    final occupied=indices.where((c)=>before[c~/7][c%7]!=0).toList();
    var destination=0;
    for(var i=0;i<occupied.length;i++){
      final a=occupied[i],value=before[a~/7][a%7],to=indices[destination++];
      output.add(_TileFlight(a,to,value));
      if(i+1<occupied.length&&before[occupied[i+1]~/7][occupied[i+1]%7]==value){
        output.add(_TileFlight(occupied[++i],to,value));
      }
    }
  }
  return output;
}

class _TileFlightPainter extends CustomPainter{
  const _TileFlightPainter(this.flights,this.t,{this.settle=0.0,this.merged=const {},this.spawned=const {}});
  final List<_TileFlight> flights;final double t,settle;
  final Set<int> merged,spawned;
  Color base(int v)=>switch(v){
    2=>const Color(0xff403267),4=>const Color(0xff59427d),8=>const Color(0xff31537e),
    16=>const Color(0xff286b89),32=>const Color(0xff258296),64=>const Color(0xff386ba1),
    128=>const Color(0xff74509b),256=>const Color(0xff94539f),512=>const Color(0xffb9688a),
    1024=>const Color(0xffc68b57),2048=>const Color(0xffdcb362),_=>const Color(0xffe4c977)
  };
  @override void paint(Canvas canvas,Size size){
    final gap=size.width*.04/7,step=(size.width-2.4-8*gap)/7+gap;
    final tile=step-gap,origin=gap+1.2;
    for(final f in flights){
      final x=origin+(f.from%7+(f.to%7-f.from%7)*t)*step;
      final y=origin+(f.from~/7+(f.to~/7-f.from~/7)*t)*step;
      final bounce=merged.contains(f.to)?1.0+.12*math.sin(math.pi*settle):spawned.contains(f.to)?(.65+.35*Curves.easeOutBack.transform(settle)).clamp(.65,1.08).toDouble():1.0;
      final rect=Rect.fromCenter(center:Offset(x+tile/2,y+tile/2),width:tile*bounce,height:tile*bounce),shape=RRect.fromRectAndRadius(rect,const Radius.circular(5));
      final color=base(f.value);
      canvas.drawRRect(shape,Paint()..shader=LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,
        colors:[Color.lerp(color,Colors.white,.30)!,color,Color.lerp(color,const Color(0xff140f28),.38)!]).createShader(rect));
      canvas.drawRRect(shape,Paint()..style=PaintingStyle.stroke..strokeWidth=1.1..color=const Color(0xbb8cdceb));
      final font=tile*bounce*(f.value>=1000 ? 0.32 : f.value>=100 ? 0.39 : 0.49);
      final tp=TextPainter(text:TextSpan(text:'${f.value}',style:TextStyle(fontSize:font,fontWeight:FontWeight.w900,color:f.value>=1024?const Color(0xff30203e):const Color(0xfffff3dc))),textDirection:TextDirection.ltr)..layout();
      tp.paint(canvas,rect.center-Offset(tp.width/2,tp.height/2));
      if(merged.contains(f.to)&&settle<1){canvas.drawRRect(shape.inflate(1),Paint()..style=PaintingStyle.stroke..strokeWidth=2..color=Colors.amberAccent.withValues(alpha:.65*(1-settle)));}
    }
  }
  @override bool shouldRepaint(covariant _TileFlightPainter old)=>true;
}
