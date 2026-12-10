import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/arena_match.dart';
import '../services/sound_effects.dart';
import '../widgets/game_board_widget.dart';
import '../widgets/arena_equipment_widgets.dart';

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
  Timer? timer,botTimer,transitionTimer;
  DateTime? deadline;
  int seconds=30, effectId=0;
  bool transitioning=true, exiting=false, allowPop=false, resultShown=false;
  ArenaItem? selected, effectItem;
  List<int> targets=[],effectCells=[];
  List<bool> increases=[];
  bool increase=true;
  int effectPoints=0, effectEnergy=0;
  int turnId=0;
  bool get polish=>Localizations.localeOf(context).languageCode=='pl';
  String tr(String pl,String en)=>polish?pl:en;
  bool get inputAllowed=>match.isHumanTurn&&!match.matchFinished&&!transitioning&&!exiting&&seconds>0;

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
    timer?.cancel();botTimer?.cancel();transitionTimer?.cancel();focus.dispose();super.dispose();
  }

  void clearSelection(){selected=null;targets=[];increases=[];increase=true;}
  void startTurn(){
    timer?.cancel();botTimer?.cancel();transitionTimer?.cancel();
    final id=++turnId;
    setState((){clearSelection();seconds=30;transitioning=true;deadline=null;});
    transitionTimer=Timer(const Duration(milliseconds:650),(){
      if(!mounted||id!=turnId||match.matchFinished) return;
      setState((){transitioning=false;deadline=DateTime.now().add(const Duration(seconds:30));});
      timer=Timer.periodic(const Duration(milliseconds:100),(_){
        if(!mounted||id!=turnId||match.matchFinished) return;
        final left=math.max(0,(deadline!.difference(DateTime.now()).inMilliseconds/1000).ceil());
        if(left!=seconds) setState(()=>seconds=left);
        if(left==0) endTurn();
      });
      if(!match.isHumanTurn) scheduleBot();
    });
  }

  bool timeValid(){
    if(transitioning||match.matchFinished) return false;
    if(deadline==null||!DateTime.now().isBefore(deadline!)){endTurn();return false;}
    return true;
  }

  void endTurn(){
    if(match.matchFinished||transitioning) return;
    timer?.cancel();botTimer?.cancel();transitionTimer?.cancel();
    setState((){clearSelection();match.endTurn();});
    if(match.matchFinished){showResult();}else{startTurn();}
  }

  void scheduleBot(){
    botTimer?.cancel();
    final id=turnId;
    botTimer=Timer(Duration(milliseconds: widget.difficulty==ArenaDifficulty.easy?1000:widget.difficulty==ArenaDifficulty.hard?700:850),(){
      if(!mounted||id!=turnId||match.isHumanTurn||!timeValid()) return;
      final action=match.botEquipmentAction();
      if(action!=null && _activateEquipment(action.item,action.cells,action.increases)){
        scheduleBot();return;
      }
      final direction=match.bestBotMove();
      if(direction==null){endTurn();return;}
      swipe(direction,bot:true);
      if(!match.isHumanTurn&&!match.matchFinished&&id==turnId) scheduleBot();
    });
  }

  void swipe(String direction,{bool bot=false}){
    if(match.isHumanTurn==bot||transitioning||selected!=null||(!bot&&exiting)||!timeValid()) return;
    final result=match.move(direction);
    if(!result.moved) return;
    setState((){effectItem=null;effectCells=[];effectPoints=result.scoreDelta;effectEnergy=result.merges;effectId++;});
    if(result.merges>0) unawaited(SoundEffects.playCollect());
    if(match.movesRemaining==0) endTurn();
  }

  bool _activateEquipment(ArenaItem item,List<int> cells,List<bool> inc){
    if(!timeValid()) return false;
    final before=match.activeScore;
    if(!match.activate(item,cells:cells,increases:inc)) return false;
    setState((){
      effectItem=item;effectCells=List.of(cells);
      if(item==ArenaItem.explosion&&cells.isNotEmpty){
        final c=cells.first;
        effectCells=List.generate(49,(i)=>i).where((i)=>(i~/7-c~/7).abs()<=1&&(i%7-c%7).abs()<=1).toList();
      }
      effectPoints=match.activeScore-before;effectEnergy=0;effectId++;clearSelection();
    });
    unawaited(item==ArenaItem.explosion||item==ArenaItem.hammer?SoundEffects.playBomb():SoundEffects.playCollect());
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
      timer?.cancel();botTimer?.cancel();transitionTimer?.cancel();
      setState(()=>match.forfeit(ArenaParticipant.player));leave();
    }else if(match.matchFinished){showResult();}
  }

  void leave(){
    timer?.cancel();botTimer?.cancel();transitionTimer?.cancel();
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

  Widget profile(ArenaParticipant p){
    final human=p==ArenaParticipant.player;
    final active=match.activeParticipant==p;
    final accent=human?const Color(0xff70dfff):const Color(0xffffb46a);
    final score=human?match.playerScore:match.botScore;
    return Expanded(child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
      AnimatedContainer(duration:const Duration(milliseconds:200),padding:const EdgeInsets.all(3),
        decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:active?accent:Colors.white30,width:2)),
        child:Icon(human?Icons.person:Icons.smart_toy_outlined,color:accent,size:23)),
      Text(human?tr('Ty','You'):'Bot',style:const TextStyle(fontSize:11,color:Colors.white70)),
      Semantics(label:human?'Twój wynik: $score':'Wynik bota: $score',child: FittedBox(fit:BoxFit.scaleDown,child:Text('$score',style:const TextStyle(fontSize:22,fontWeight:FontWeight.w900,color:Colors.white)))),
      ArenaEnergy(value:match.energy[p]!,accent:accent),
      const SizedBox(height:3),
      Row(mainAxisAlignment:MainAxisAlignment.center,children:[for(final item in match.deck(p).abilities)
        Flexible(child:Padding(padding:const EdgeInsets.symmetric(horizontal:1),child:ArenaItemView(item:item,mini:true,polish:polish,enabled:match.energy[p]!>=item.cost,onTap:()=>showArenaItem(context,item,polish))))]),
    ]));
  }

  Widget hud()=>SizedBox(height:144,child:Stack(fit:StackFit.expand,children:[
    const ArenaFrame(name:'match_hud_panel'),
    Padding(padding:const EdgeInsets.symmetric(horizontal:10,vertical:7),child:Row(children:[
      profile(ArenaParticipant.player),
      Expanded(child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
        Text(match.overtime?tr('DOGRYWKA ${match.round-10}','OVERTIME ${match.round-10}'):'${match.round}/10',style:const TextStyle(fontWeight:FontWeight.bold,color:Colors.white,fontSize:13)),
        Semantics(label:'Pozostały czas: $seconds s',child:Text('$seconds s',style:TextStyle(color:seconds<=5?Colors.redAccent:Colors.white,fontSize:21,fontWeight:FontWeight.w900))),
        Semantics(label:'Pozostałe ruchy: ${match.movesRemaining}',child:Text('${match.movesRemaining} ${tr('ruchy','moves')}',style:const TextStyle(fontSize:12,color:Colors.white))),
        IconButton(tooltip:tr('Menu meczu','Match menu'),visualDensity:VisualDensity.compact,onPressed:confirmExit,icon:const Icon(Icons.more_horiz,color:Colors.white)),
      ])),
      profile(ArenaParticipant.bot),
    ]))
  ]));

  Widget powers(ArenaParticipant p)=>Row(mainAxisSize:MainAxisSize.min,children:[
    for(final item in match.deck(p).powers)
      Padding(padding:const EdgeInsets.symmetric(horizontal:2),child:SizedBox(width:49,height:58,
        child:ArenaItemView(item:item,polish:polish,used:match.usedPowers[p]!.contains(item),
          enabled:!match.usedPowers[p]!.contains(item),selected:selected==item&&p==ArenaParticipant.player,
          onTap:p==ArenaParticipant.player?()=>choose(item):()=>showArenaItem(context,item,polish))))
  ]);

  Widget board(double size)=>SizedBox(width:size,height:size,child:Stack(fit:StackFit.expand,children:[
    Container(key:const Key('arena-board-frame'),padding:const EdgeInsets.all(4),decoration:BoxDecoration(
      color:const Color(0xff2b2046),border:Border.all(color:const Color(0xffc7a361),width:2),borderRadius:BorderRadius.circular(12)),
      child:GameBoardWidget(board:match.board,boardSize:7,onSwipe:swipe,onTileTap:tapTile,
        isBombMode:selected!=null,neonStyle:true,fillAvailableSpace:true,arenaStyle:true,
        arenaSelected:targets.toSet(),arenaValid:selected==null?null:List.generate(49,(i)=>i).where((i)=>match.validTarget(selected!,targets,i,increase:increase)).toSet())),
    if(effectItem!=null||effectPoints>0||effectEnergy>0)
      IgnorePointer(child:TweenAnimationBuilder<double>(key:ValueKey(effectId),tween:Tween(begin:0,end:1),
        duration:Duration(milliseconds:effectItem==ArenaItem.explosion?550:420),builder:(context,t,_)=>CustomPaint(
          painter:_ArenaEffectPainter(t,effectCells,effectItem,effectPoints,effectEnergy)))),
    if(effectItem!=null&&effectCells.isNotEmpty)
      IgnorePointer(child:TweenAnimationBuilder<double>(key:ValueKey('icon-$effectId'),tween:Tween(begin:0,end:1),
        duration:const Duration(milliseconds:420),builder:(context,t,_) {
          final first=effectCells.first;final last=effectCells.last;
          final cx=(first%7+.5+(last%7-first%7)*t)*size/7;
          final cy=(first~/7+.5+(last~/7-first~/7)*t)*size/7;
          final iconSize=size/7*1.25;
          return Stack(children:[Positioned(left:cx-iconSize/2,top:cy-iconSize/2,
            child:Opacity(opacity:(1-t).clamp(0.0,1.0).toDouble(),child:Transform.rotate(angle:effectItem==ArenaItem.hammer?-1.0*(1-t):0,
              child:Image.asset(effectItem!.asset,width:iconSize,height:iconSize))))]);
        })),
  ]));

  Widget instruction(){
    final item=selected;
    if(item==null)return Text(transitioning?tr('Zmiana tury','Changing turn'):match.isHumanTurn?tr('Twoja tura','Your turn'):tr('Tura bota','Bot turn'),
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
        final boardSize=math.max(80.0,math.min(c.maxWidth-14,c.maxHeight-310));
        return Padding(padding:const EdgeInsets.symmetric(horizontal:7),child:Column(children:[
          hud(),
          SizedBox(height:76,child:Stack(fit:StackFit.expand,children:[
            const ArenaFrame(name:'active_abilities_panel'),
            AnimatedSwitcher(duration:const Duration(milliseconds:180),child:Row(key:ValueKey(match.activeParticipant),mainAxisAlignment:MainAxisAlignment.center,children:[
              for(final item in match.deck(match.activeParticipant).abilities)
                Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:6,vertical:4),child:ArenaItemView(item:item,polish:polish,
                  selected:selected==item,enabled:match.available(item),onTap:match.isHumanTurn?()=>choose(item):()=>showArenaItem(context,item,polish))))
            ]))
          ])),
          SizedBox(height:24,child:FittedBox(fit:BoxFit.scaleDown,child:SizedBox(width:math.max(100.0,c.maxWidth-20),height:38,child:instruction()))),
          Expanded(child:Center(child:board(boardSize))),
          SizedBox(height:61,child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
            powers(ArenaParticipant.player),
            if(match.overcharges[match.activeParticipant]!>0) Flexible(child:Text('+${match.overcharges[match.activeParticipant]!*50}%',style:const TextStyle(color:Colors.amber,fontWeight:FontWeight.bold))),
            powers(ArenaParticipant.bot),
          ])),
        ]));
      }))
    ]))));
}

class _ArenaEffectPainter extends CustomPainter{
  final double t;final List<int> cells;final ArenaItem? item;final int points,energy;
  _ArenaEffectPainter(this.t,this.cells,this.item,this.points,this.energy);
  @override
  void paint(Canvas canvas,Size size){
    if(t>=1)return;
    final color=item==ArenaItem.explosion||item==ArenaItem.hammer?Colors.orangeAccent:item==ArenaItem.reduce?Colors.redAccent:Colors.cyanAccent;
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
