import 'dart:math';

import 'package:firstgame/services/arena_match.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Arena starts with a 7x7 board and twenty-four initial twos', () {
    final match = ArenaMatch(humanStarts: true, random: Random(7));

    expect(match.board, hasLength(ArenaMatch.boardSize));
    expect(
        match.board.every((row) => row.length == ArenaMatch.boardSize), isTrue);
    expect(match.board.expand((row) => row).where((value) => value == 2),
        hasLength(ArenaMatch.initialTiles));
    expect(match.board.expand((row) => row).where((value) => value != 0),
        hasLength(ArenaMatch.initialTiles));
    expect(match.isHumanTurn, isTrue);
  });

  test('Each turn starts with fresh tiles, including higher tiles later', () {
    for (final (round, value) in [(1, 2), (3, 2), (4, 4), (6, 4), (7, 8), (11, 8)]) {
      final match = ArenaMatch(humanStarts: true, random: _HighRollRandom());
      match.round = round;
      match.board = List.generate(
        ArenaMatch.boardSize,
        (_) => List.filled(ArenaMatch.boardSize, 0),
      );

      match.endTurn();

      final tiles = match.board.expand((row) => row).where((tile) => tile != 0);
      expect(tiles, hasLength(round<=3?24:round<=6?26:28));
      expect(tiles.every((tile) => tile == value), isTrue);
      expect(match.activeParticipant, ArenaParticipant.bot);
    }
  });

  test('Arena awards points only to the participant taking the move', () {
    final match = ArenaMatch(humanStarts: true, random: Random(1));
    match.board = List.generate(7, (_) => List.filled(7, 0));
    match.board[0][0] = 2;
    match.board[0][1] = 2;

    final result = match.move('left');

    expect(result.moved, isTrue);
    expect(result.scoreDelta, 4);
    expect(match.playerScore, 4);
    expect(match.botScore, 0);
    expect(match.movesRemaining, 2);
  });

  test('Arena alternates participants and finishes after all rounds', () {
    final match = ArenaMatch(humanStarts: false, random: Random(2));

    expect(match.isHumanTurn, isFalse);
    match.playerScore=4;
    for (var round = 1; round <= ArenaMatch.roundsPerMatch; round++) {
      match.endTurn();
      expect(match.isHumanTurn, isTrue);
      match.endTurn();
      if (round < ArenaMatch.roundsPerMatch) {
        expect(match.round, round + 1);
        expect(match.isHumanTurn, isFalse);
      }
    }

    expect(match.matchFinished, isTrue);
  });

  test('Forfeit ends the match and prevents further moves', () {
    final match = ArenaMatch(humanStarts: true, random: Random(3));

    match.forfeit(ArenaParticipant.player);

    expect(match.matchFinished, isTrue);
    expect(match.forfeitedBy, ArenaParticipant.player);
    expect(match.movesRemaining, 0);
    expect(match.move('left').moved, isFalse);
  });
  test('Natural merges generate individual energy, not score-based energy', () {
    final m = ArenaMatch(humanStarts: true, random: Random(4));
    m.board=List.generate(7,(_)=>List.filled(7,0));
    m.board[0]=[2,2,4,4,0,0,0];
    final r=m.move('left');
    expect(r.merges,2); expect(r.scoreDelta,12);
    expect(m.energy[ArenaParticipant.player],2);
    expect(m.energy[ArenaParticipant.bot],0);
    m.endTurn();
    expect(m.activeEnergy,0);
    m.endTurn();
    expect(m.activeEnergy,2);
  });

  test('Extra moves can stack, cost energy immediately, and expire at turn end', () {
    final m=ArenaMatch(humanStarts:true,random:Random(5));
    m.energy[ArenaParticipant.player]=40;
    expect(m.activate(ArenaItem.extraMove),isTrue);
    expect(m.activate(ArenaItem.extraMove),isTrue);
    expect(m.activate(ArenaItem.extraMove),isFalse);
    expect(m.movesRemaining,5);expect(m.activeEnergy,0);
    m.endTurn();expect(m.movesRemaining,3);
  });

  test('Explosion validates first, clears a 3x3 area and awards no points', () {
    final m=ArenaMatch(humanStarts:true);
    m.board=List.generate(7,(_)=>List.filled(7,8));
    m.energy[ArenaParticipant.player]=24;
    expect(m.activate(ArenaItem.explosion,cells:[49]),isFalse);
    expect(m.activeEnergy,24);
    expect(m.activate(ArenaItem.explosion,cells:[24]),isTrue);
    expect(m.board.expand((r)=>r).where((v)=>v==0),hasLength(9));
    expect(m.activeEnergy,0);expect(m.playerScore,0);expect(m.movesRemaining,3);
  });

  test('Fusion requires two different valid pairs and gives points but no energy', () {
    final m=ArenaMatch(humanStarts:true);
    m.board=List.generate(7,(_)=>List.filled(7,0));
    m.board[0]=[4,4,8,8,0,0,0];
    m.energy[ArenaParticipant.player]=24;
    expect(m.activate(ArenaItem.fusion,cells:[0,1,1,2]),isFalse);
    expect(m.activate(ArenaItem.fusion,cells:[0,1]),isFalse);
    expect(m.activeEnergy,24);
    expect(m.activate(ArenaItem.fusion,cells:[0,1,2,3]),isTrue);
    expect(m.board[0], [0,8,0,16,0,0,0]);
    expect(m.playerScore,24);expect(m.activeEnergy,0);
  });

  test('Overcharge stacks and applies only to the next valid swipe', () {
    final m=ArenaMatch(humanStarts:true,playerDeck:ArenaDeck.preset(1));
    m.board=List.generate(7,(_)=>List.filled(7,0));
    m.board[0]=[8,8,0,0,0,0,0];
    m.energy[ArenaParticipant.player]=52;
    expect(m.activate(ArenaItem.overcharge),isTrue);
    expect(m.activate(ArenaItem.overcharge),isTrue);
    final r=m.move('left');
    expect(r.scoreDelta,32);expect(m.activeEnergy,1);
    expect(m.overcharges[ArenaParticipant.player],0);
  });

  test('Reactor copies a chosen source to two distinct empty cells without points', () {
    final m=ArenaMatch(humanStarts:true,playerDeck:ArenaDeck.preset(1));
    m.board=List.generate(7,(_)=>List.filled(7,0));m.board[0][0]=256;
    m.energy[ArenaParticipant.player]=30;
    expect(m.activate(ArenaItem.reactor,cells:[1,2,3]),isFalse);
    expect(m.activate(ArenaItem.reactor,cells:[0,1,1]),isFalse);
    expect(m.activate(ArenaItem.reactor,cells:[0,1,2,3,4]),isFalse);
    expect(m.activate(ArenaItem.reactor,cells:[0,1]),isFalse);
    expect(m.activeEnergy,30);
    expect(m.activate(ArenaItem.reactor,cells:[0,8,24]),isTrue);
    expect([for(final c in [0,8,24])m.tile(c)],[256,256,256]);
    expect(m.board.expand((r)=>r).where((v)=>v>0),hasLength(3));
    expect(m.playerScore,0);expect(m.activeEnergy,0);expect(m.earnedEnergy[ArenaParticipant.player],0);
    expect(m.spentEnergy[ArenaParticipant.player],30);
    expect(m.abilitiesUsed[ArenaParticipant.player],1);
  });

  test('Reactor requires two free cells before choosing a source',(){
    final m=ArenaMatch(humanStarts:true,playerDeck:ArenaDeck.preset(1));
    m.board=List.generate(7,(_)=>List.filled(7,64));m.board[0][1]=0;
    m.energy[ArenaParticipant.player]=30;
    expect(m.validTarget(ArenaItem.reactor,[],0),isFalse);
    expect(m.activate(ArenaItem.reactor,cells:[0,1,2]),isFalse);
    expect(m.activeEnergy,30);
  });

  test('Fusion has no value cap and milestone bonuses still apply',(){
    final m=ArenaMatch(humanStarts:true);
    m.board=List.generate(7,(_)=>List.filled(7,0));
    m.board[0]=[128,128,256,256,0,0,0];
    m.energy[ArenaParticipant.player]=24;
    expect(m.activate(ArenaItem.fusion,cells:[0,1,2,3]),isTrue);
    expect(m.board[0],[0,256,0,512,0,0,0]);
    expect(m.playerScore,768);
    expect(m.activeEnergy,12);
    expect(m.earnedEnergy[ArenaParticipant.player],12);
    expect(m.spentEnergy[ArenaParticipant.player],24);
  });

  test('Overcharge has no point cap and remains additive per activation',(){
    final m=ArenaMatch(humanStarts:true,playerDeck:ArenaDeck.preset(1));
    m.board=List.generate(7,(_)=>List.filled(7,0));
    m.board[0]=[256,256,0,0,0,0,0];
    m.energy[ArenaParticipant.player]=52;
    expect(m.activate(ArenaItem.overcharge),isTrue);
    expect(m.activate(ArenaItem.overcharge),isTrue);
    expect(m.move('left').scoreDelta,1024);
    expect(m.playerScore,1024);
    expect(m.activeEnergy,21); // 5 thresholds, one natural merge
    expect(m.overcharges[ArenaParticipant.player],0);
  });

  test('Bot saves energy instead of fusing low-value pairs',(){
    for(final difficulty in ArenaDifficulty.values){
      final m=ArenaMatch(humanStarts:false,difficulty:difficulty,botDeck:ArenaDeck(
        [ArenaItem.fusion,ArenaItem.reactor,ArenaItem.overcharge],[ArenaItem.hammer,ArenaItem.reduce]));
      m.board=List.generate(7,(_)=>List.filled(7,0));
      m.board[0]=[2,2,2,2,0,0,0];
      m.energy[ArenaParticipant.bot]=30;
      final before=m.board.expand((r)=>r).toList();
      expect(m.botEquipmentAction(),isNull);
      expect(m.activeEnergy,30);
      expect(m.board.expand((r)=>r),before);
    }
  });

  test('Bot finds valuable high-tile fusion and preview does not spend energy',(){
    final m=ArenaMatch(humanStarts:false,difficulty:ArenaDifficulty.hard,botDeck:ArenaDeck(
      [ArenaItem.fusion,ArenaItem.extraMove,ArenaItem.explosion],[ArenaItem.hammer,ArenaItem.reduce]));
    m.round=5;m.energy[ArenaParticipant.bot]=24;
    m.board=List.generate(7,(_)=>List.filled(7,0));
    m.board[0][0]=256;m.board[1][2]=256;
    m.board[4][1]=128;m.board[6][5]=128;
    final before=m.board.expand((r)=>r).toList();
    final action=m.botEquipmentAction();
    expect(action,isNotNull);
    expect(action!.item,ArenaItem.fusion);
    expect(m.activeEnergy,24);
    expect(m.board.expand((r)=>r),before);
    expect(m.activate(action.item,cells:action.cells),isTrue);
    expect(m.botScore,768);
  });

  test('Self-play evaluates the active deck symmetrically without enabling normal human bot actions',(){
    final deck=ArenaDeck([ArenaItem.fusion,ArenaItem.extraMove,ArenaItem.explosion],
      [ArenaItem.hammer,ArenaItem.reduce]);
    final human=ArenaMatch(humanStarts:true,random:Random(42),difficulty:ArenaDifficulty.hard,
      playerDeck:deck,botDeck:ArenaDeck.preset(2));
    final bot=ArenaMatch(humanStarts:false,random:Random(42),difficulty:ArenaDifficulty.hard,
      playerDeck:ArenaDeck.preset(2),botDeck:deck);
    for(final m in [human,bot]){
      m.round=5;
      m.energy[m.activeParticipant]=24;
      m.board=List.generate(7,(_)=>List.filled(7,0));
      m.board[0][0]=256;m.board[1][2]=256;
      m.board[4][1]=128;m.board[6][5]=128;
    }
    expect(human.botEquipmentAction(),isNull);
    final first=human.botEquipmentAction(selfPlay:true);
    final second=bot.botEquipmentAction();
    expect(first,isNotNull);
    expect(second,isNotNull);
    expect(first!.item,second!.item);
    expect(first.cells,second.cells);
    expect(first.utility,second.utility);
  });

  test('Amplification and degradation affect exactly two tiles, without upper gameplay cap', () {
    final m=ArenaMatch(humanStarts:true,playerDeck:ArenaDeck.preset(2));
    m.board=List.generate(7,(_)=>List.filled(7,0));
    m.board[0]=[2,4,16,128,256,0,0];
    m.energy[ArenaParticipant.player]=50;
    expect(m.activate(ArenaItem.amplify,cells:[0,1,3]),isFalse);
    expect(m.activate(ArenaItem.degrade,cells:[0,1]),isFalse);
    expect(m.activate(ArenaItem.amplify,cells:[0,0]),isFalse);
    expect(m.activeEnergy,50);expect(m.board[0],[2,4,16,128,256,0,0]);
    expect(m.activate(ArenaItem.amplify,cells:[0,4]),isTrue);
    expect(m.board[0],[4,4,16,128,512,0,0]);
    expect(m.activeEnergy,25);
    expect(m.activate(ArenaItem.degrade,cells:[0,3]),isTrue);
    expect(m.board[0],[2,4,16,64,512,0,0]);
    expect(m.activeEnergy,0);expect(m.playerScore,0);expect(m.movesRemaining,3);
  });

  test('Score milestone energy pays each participant independently, including multiple steps',(){
    final m=ArenaMatch(humanStarts:true,random:Random(42));
    m.board=List.generate(7,(_)=>List.filled(7,0));
    m.board[0]=[256,256,0,0,0,0,0];
    expect(m.move('left').scoreDelta,512);
    expect(m.activeEnergy,9); // one merge and two milestones
    expect(m.milestoneEnergy[ArenaParticipant.player],8);
    expect(m.earnedEnergy[ArenaParticipant.player],9);
    m.board=List.generate(7,(_)=>List.filled(7,0));
    m.board[0]=[2,2,0,0,0,0,0];
    m.move('left');
    expect(m.activeEnergy,10);
    expect(m.milestoneEnergy[ArenaParticipant.player],8);
    m.endTurn();
    m.board=List.generate(7,(_)=>List.filled(7,0));m.board[0]=[128,128,0,0,0,0,0];
    m.move('left');
    expect(m.activeEnergy,5);
    expect(m.milestoneEnergy[ArenaParticipant.bot],4);
    expect(m.energy[ArenaParticipant.player],10);
  });

  test('Each participant earns at most 20 milestone energy even after huge scores',(){
    final m=ArenaMatch(humanStarts:true,random:Random(42));
    for(final participant in [ArenaParticipant.player,ArenaParticipant.bot]){
      expect(m.activeParticipant,participant);
      m.board=List.generate(7,(_)=>List.filled(7,0));
      m.board[0]=[512,512,0,0,0,0,0];
      expect(m.move('left').scoreDelta,1024);
      expect(m.milestoneEnergy[participant],20);
      expect(m.activeEnergy,21);
      m.board=List.generate(7,(_)=>List.filled(7,0));
      m.board[0]=[524288,524288,0,0,0,0,0];
      expect(m.move('left').scoreDelta,1048576);
      expect(m.milestoneEnergy[participant],20);
      expect(m.activeEnergy,22);
      expect(m.earnedEnergy[participant],22);
      m.endTurn();
    }
    expect(m.energy[ArenaParticipant.player],22);
    expect(m.energy[ArenaParticipant.bot],22);
  });

  test('Milestone cap does not reset when energy is spent or a new turn starts',(){
    final m=ArenaMatch(humanStarts:true,random:Random(43));
    m.board=List.generate(7,(_)=>List.filled(7,0));
    m.board[0]=[512,512,0,0,0,0,0];
    m.move('left');
    expect(m.activate(ArenaItem.extraMove),isTrue);
    expect(m.activeEnergy,1);
    m.endTurn();m.endTurn();
    m.board=List.generate(7,(_)=>List.filled(7,0));
    m.board[0]=[1024,1024,0,0,0,0,0];
    m.move('left');
    expect(m.activeEnergy,2);
    expect(m.milestoneEnergy[ArenaParticipant.player],20);
  });

  test('Refill raises target at round boundaries and never deletes existing tiles',(){
    final m=ArenaMatch(humanStarts:true,random:Random(15));
    m.round=3;m.endTurn();m.board=List.generate(7,(_)=>List.filled(7,0));m.endTurn();
    expect(m.round,4);expect(m.turnStartTileTarget,26);expect(m.lastTurnSpawns,hasLength(26));
    m.round=6;m.endTurn();m.board=List.generate(7,(_)=>List.filled(7,0));m.endTurn();
    expect(m.round,7);expect(m.turnStartTileTarget,28);expect(m.lastTurnSpawns,hasLength(28));
    m.board=List.generate(7,(_)=>List.filled(7,4));m.endTurn();
    expect(m.lastTurnSpawns,isEmpty);expect(m.board.expand((r)=>r).every((v)=>v==4),isTrue);
  });

  test('Old deck migration keeps the other two abilities and both powers',(){
    final migrated=ArenaDeck.decode('transmutation,extraMove,reactor,reduce,hammer',2);
    expect(migrated.abilities,[ArenaItem.amplify,ArenaItem.extraMove,ArenaItem.reactor]);
    expect(migrated.powers,[ArenaItem.reduce,ArenaItem.hammer]);
    expect(ArenaDeck.decode(migrated.encode(),0).items,migrated.items);
    expect(ArenaItem.values.where((x)=>!x.isPower),hasLength(7));
    expect(ArenaItem.values.where((x)=>x.isPower),hasLength(4));
  });

  test('Engine records every source, its exact destination and actual spawn',(){
    for(final d in ['left','right','up','down']){
      final m=ArenaMatch(humanStarts:true,random:Random(42));
      m.board=List.generate(7,(_)=>List.filled(7,0));
      for(final c in [0,1,2,3,7,14,21]){m.board[c~/7][c%7]=2;}
      final before=m.board.expand((r)=>r).toList();
      final result=m.move(d);
      expect(result.moved,isTrue);
      expect(result.motions.map((m)=>m.from).toSet(),{for(var c=0;c<49;c++)if(before[c]>0)c});
      final reconstructed=List.filled(49,0);
      for(final motion in result.motions){
        expect(motion.value,before[motion.from]);
        reconstructed[motion.to]+=motion.value;
      }
      final spawn=result.spawnedCell!;
      expect(reconstructed[spawn],0);
      reconstructed[spawn]=m.tile(spawn);
      expect(reconstructed,m.board.expand((r)=>r).toList());
      expect(result.merges,result.motions.length-result.motions.map((m)=>m.to).toSet().length);
    }
  });

  test('Initial and refill spawn cells are exact, distinct, and preserve existing tiles',(){
    final m=ArenaMatch(humanStarts:true,random:Random(43));
    expect(m.lastTurnSpawns.toSet(),{for(var c=0;c<49;c++)if(m.tile(c)>0)c});
    expect(m.lastTurnSpawns,hasLength(24));
    m.board=List.generate(7,(_)=>List.filled(7,0));
    m.board[3][3]=64;
    m.endTurn();
    expect(m.lastTurnSpawns,hasLength(23));
    expect(m.lastTurnSpawns.toSet(),hasLength(23));
    expect(m.lastTurnSpawns, isNot(contains(24)));
    expect(m.tile(24),64);
    expect(m.board.expand((r)=>r).where((v)=>v>0),hasLength(24));
  });

  test('Each free power is usable once, independently for each participant', () {
    final m=ArenaMatch(humanStarts:true,botDeck:ArenaDeck.standard());
    m.board=List.generate(7,(_)=>List.filled(7,0));
    m.board[0]=[2,4,8,16,0,0,0];
    expect(m.activate(ArenaItem.hammer,cells:[4]),isFalse);
    expect(m.activate(ArenaItem.hammer,cells:[0]),isTrue);
    expect(m.activate(ArenaItem.hammer,cells:[1]),isFalse);
    expect(m.activate(ArenaItem.swap,cells:[1,2]),isTrue);
    expect(m.board[0],[0,8,4,16,0,0,0]);expect(m.movesRemaining,3);
    m.endTurn();
    expect(m.available(ArenaItem.hammer),isTrue);
  });

  test('Relocate and reduce work and do not spend a normal move', () {
    final m=ArenaMatch(humanStarts:true,playerDeck:ArenaDeck(
      ArenaDeck.standard().abilities,[ArenaItem.relocate,ArenaItem.reduce]));
    m.board=List.generate(7,(_)=>List.filled(7,0));m.board[0][0]=8;m.board[0][1]=2;
    expect(m.activate(ArenaItem.relocate,cells:[0,1]),isFalse);
    expect(m.activate(ArenaItem.relocate,cells:[0,2]),isTrue);
    expect(m.activate(ArenaItem.reduce,cells:[1]),isFalse);
    expect(m.activate(ArenaItem.reduce,cells:[2]),isTrue);
    expect(m.board[0],[0,2,4,0,0,0,0]);
    expect(m.movesRemaining,3);expect(m.activeEnergy,0);
  });

  test('Ties start overtime; both participants get a turn before result', () {
    final m=ArenaMatch(humanStarts:true);
    m.round=10;m.playerScore=100;m.botScore=100;
    m.energy[ArenaParticipant.player]=27;
    m.endTurn();m.endTurn();
    expect(m.matchFinished,isFalse);expect(m.round,11);expect(m.activeEnergy,27);
    m.playerScore=104;m.endTurn();expect(m.matchFinished,isFalse);
    m.endTurn();expect(m.matchFinished,isTrue);
  });

  test('No equipment after last movement or forfeit; deck persistence validates', () {
    final m=ArenaMatch(humanStarts:true);
    m.energy[ArenaParticipant.player]=100;m.movesRemaining=0;
    expect(m.activate(ArenaItem.extraMove),isFalse);
    expect(m.activate(ArenaItem.hammer,cells:[0]),isFalse);
    expect(ArenaDeck.decode(ArenaDeck.preset(1).encode(),0).items,ArenaDeck.preset(1).items);
    expect(ArenaDeck.decode('invalid',2).items,ArenaDeck.preset(2).items);
  });

  for(final level in ArenaDifficulty.values) {
    test('Bot plays legal actions across a seeded match: ${level.name}', () {
      final m=ArenaMatch(humanStarts:false,random:Random(11),difficulty:level,botDeck:ArenaDeck.preset(2));
      for(var turn=0;turn<24&&!m.matchFinished;turn++){
        var actions=0;
        while(m.movesRemaining>0&&actions++<35){
          final a=m.botEquipmentAction();
          if(a!=null){expect(m.activate(a.item,cells:a.cells),isTrue);continue;}
          final direction=m.bestBotMove();
          if(direction==null)break;
          expect(m.move(direction).moved,isTrue);
        }
        expect(m.activeEnergy,greaterThanOrEqualTo(0));
        m.endTurn();
      }
    });
  }

}

class _HighRollRandom implements Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.99;

  @override
  int nextInt(int max) => 0;
}
