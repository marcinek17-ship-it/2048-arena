import 'dart:math';
import 'package:firstgame/services/arena_match.dart';
import 'package:firstgame/widgets/arena_board.dart';
import 'package:flutter_test/flutter_test.dart';

List<List<int>> copy(ArenaMatch m)=>m.board.map((r)=>List<int>.of(r)).toList();

void main(){
  test('Merge shows its new value at contact; actual spawned tile grows after contact',(){
    final m=ArenaMatch(humanStarts:true,random:Random(101));
    m.board=List.generate(7,(_)=>List.filled(7,0));
    m.board[0]=[0,4,0,4,0,0,0];
    final before=copy(m),move=m.move('left');
    final p=ArenaBoardPlayback(kind:ArenaPlaybackKind.swipe,before:before,after:copy(m),
      durationMs:330,slideMs:155,motions:move.motions,spawned:[move.spawnedCell!]);
    expect(p.sample(0).map((t)=>t.value),[4,4]);
    expect(p.sample(154).map((t)=>t.value),[4,4]);
    final atContact=p.sample(155).where((t)=>t.scale>0).toList();
    expect(atContact,hasLength(1));
    expect(atContact.single.value,8);
    expect(atContact.single.x,0);expect(atContact.single.y,0);
    final afterContact=p.sample(210);
    expect(afterContact.firstWhere((t)=>t.id=='cell-0').scale,greaterThan(1));
    final spawned=afterContact.firstWhere((t)=>t.id=='cell-${move.spawnedCell}');
    expect(spawned.scale,greaterThan(0));expect(spawned.scale,lessThan(1));
    final last=p.sample(330);
    expect(last.every((t)=>t.scale==1),isTrue);
    expect(last.length,m.board.expand((r)=>r).where((v)=>v>0).length);
  });

  test('Initial reveal and refill preserve existing cells and finish with actual engine board',(){
    final m=ArenaMatch(humanStarts:true,random:Random(102));
    final empty=List.generate(7,(_)=>List.filled(7,0));
    final initial=ArenaBoardPlayback(kind:ArenaPlaybackKind.refill,before:empty,after:copy(m),
      durationMs:1000,spawned:m.lastTurnSpawns);
    expect(initial.sample(0),isEmpty);
    expect(initial.sample(450).length,inInclusiveRange(1,23));
    expect(initial.sample(1000),hasLength(24));
    m.board=copy(m);
    for(var r=0;r<7;r++){for(var c=0;c<7;c++){m.board[r][c]=0;}}
    m.board[3][3]=64;
    final before=copy(m);
    m.endTurn();
    final refill=ArenaBoardPlayback(kind:ArenaPlaybackKind.refill,before:before,after:copy(m),
      durationMs:600,spawned:m.lastTurnSpawns);
    expect(refill.sample(0).single.value,64);
    expect(refill.sample(300).firstWhere((t)=>t.id=='cell-24').scale,1);
    expect(refill.sample(600),hasLength(24));
  });

  test('Equipment transfer and reactor use the same presentation',(){
    final before=List.generate(7,(_)=>List.filled(7,0));
    before[0][0]=8;before[0][1]=4;
    final after=before.map((r)=>List<int>.of(r)).toList();
    after[0][0]=4;after[0][1]=8;
    final swap=ArenaBoardPlayback(kind:ArenaPlaybackKind.equipment,before:before,after:after,durationMs:1200,
      slideMs:420,contactMs:720,motions:[const ArenaTileMotion(0,1,8),const ArenaTileMotion(1,0,4)]);
    expect(swap.sample(200).firstWhere((t)=>t.id=='cell-0').value,8);
    expect(swap.sample(720).firstWhere((t)=>t.id=='cell-0').value,4);
    final reactorAfter=before.map((r)=>List<int>.of(r)).toList();
    for(final c in [2,3,4,5]){reactorAfter[0][c]=8;}
    final reactor=ArenaBoardPlayback(kind:ArenaPlaybackKind.equipment,before:before,after:reactorAfter,
      durationMs:1200,contactMs:720,spawned:[2,3,4,5]);
    expect(reactor.sample(719),hasLength(2));
    expect(reactor.sample(721).where((t)=>t.scale>0),hasLength(6));
    expect(reactor.sample(1200).every((t)=>t.scale==1),isTrue);
  });
}
