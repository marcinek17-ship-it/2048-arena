// Pure Dart benchmark. No Flutter widgets, timers or network.
// dart run tool/arena_balance.dart 1000 normal 20261211
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:firstgame/services/arena_match.dart';

List<List<T>> combinations<T>(List<T> items,int n){
  final result=<List<T>>[];
  void visit(int start,List<T> prefix){
    if(prefix.length==n){result.add(List<T>.of(prefix));return;}
    for(var i=start;i<=items.length-(n-prefix.length);i++){
      prefix.add(items[i]);visit(i+1,prefix);prefix.removeLast();
    }
  }
  visit(0,<T>[]);
  return result;
}

class Stats{
  int games=0,wins=0,score=0,earned=0,spent=0,bonus=0,uses=0,powers=0;
  int openingEnergy=0,openingScore=0,unused=0;
  int starts=0,startWins=0,secondWins=0,firstUseSum=0,firstUseCount=0;
  void add({required bool won,required bool started,required int points,
    required int gained,required int paid,required int milestones,required int abilityUses,
    required int powerUses,required int openEnergy,required int openScore,
    required int remaining,required int? firstUse}){
    games++;if(won)wins++;
    if(started){starts++;if(won)startWins++;}
    else if(won){secondWins++;}
    score+=points;earned+=gained;spent+=paid;bonus+=milestones;
    uses+=abilityUses;powers+=powerUses;openingEnergy+=openEnergy;openingScore+=openScore;
    unused+=remaining;
    if(firstUse!=null){firstUseSum+=firstUse;firstUseCount++;}
  }
  double mean(int sum,int n)=>n==0?0:sum/n;
  Map<String,Object?> json()=>{'games':games,'wins':wins,
    'winRate':mean(wins,games),'starts':starts,'startWinRate':mean(startWins,starts),
    'secondWinRate':mean(secondWins,games-starts),'meanScore':mean(score,games),
    'meanEnergyEarned':mean(earned,games),'meanEnergySpent':mean(spent,games),
    'meanMilestoneEnergy':mean(bonus,games),'meanUnusedEnergy':mean(unused,games),
    'meanAbilityUses':mean(uses,games),'meanPowerUses':mean(powers,games),
    'meanOpeningEnergy':mean(openingEnergy,games),'meanOpeningScore':mean(openingScore,games),
    'meanFirstAbilityRound':firstUseCount==0?null:mean(firstUseSum,firstUseCount),
    'gamesWithAbilityUse':firstUseCount};
}

class ItemStats{
  int equipped=0,wins=0,uses=0,matchesUsed=0,points=0,energy=0,firstRoundSum=0;
  void add(int count,bool won,int directPoints,int spent,int? firstRound){
    equipped++;if(won)wins++;
    uses+=count;points+=directPoints;energy+=spent;
    if(count>0){matchesUsed++;firstRoundSum+=firstRound!;}
  }
  Map<String,Object?> json()=>{'equipped':equipped,'wins':wins,
    'equippedWinRate':equipped==0?0:wins/equipped,
    'activations':uses,'matchesUsed':matchesUsed,
    'useRate':equipped==0?0:matchesUsed/equipped,
    'meanActivationsWhenEquipped':equipped==0?0:uses/equipped,
    'meanFirstUseRound':matchesUsed==0?null:firstRoundSum/matchesUsed,
    'directActivationPoints':points,'energySpent':energy};
}

double percentile(List<int> sorted,double fraction)=>sorted.isEmpty?0:
  sorted[((sorted.length-1)*fraction).round()].toDouble();

void main(List<String> args){
  final count=args.isEmpty?1000:int.parse(args[0]);
  final difficulty=args.length>1?ArenaDifficulty.values.byName(args[1]):ArenaDifficulty.normal;
  final seed=args.length>2?int.parse(args[2]):20261211;
  if(count<2||count.isOdd){throw ArgumentError('Match count must be positive and even (at least 2).');}
  final random=Random(seed);
  final allDecks=<ArenaDeck>[
    for(final a in combinations(ArenaItem.values.where((x)=>!x.isPower).toList(),3))
      for(final p in combinations(ArenaItem.values.where((x)=>x.isPower).toList(),2))
        ArenaDeck(a,p)
  ]..shuffle(random);
  final deckStats={for(final d in allDecks)d.encode():Stats()};
  final itemStats={for(final i in ArenaItem.values)i:ItemStats()};
  final starter=Stats(),second=Stats(),mirrorStarter=Stats(),crossStarter=Stats();
  final scores=<int>[],highestTiles=<int>[],margins=<int>[],openingGaps=<int>[];
  final details=<Map<String,Object?>>[];
  final failures=<Map<String,Object?>>[];
  final actionCounts=<int>[];
  var completed=0,overtime=0,maxRound=0,over100k=0,over1m=0;
  var crossCompleted=0,mirrorCompleted=0,fullPairs=0,starterSweep=0,secondSweep=0,splitPairs=0;
  final clock=Stopwatch()..start();
  final pairCount=count~/2;
  final crossPairs=(pairCount*.84).round();
  for(var pair=0;pair<pairCount;pair++){
    final mirror=pair>=crossPairs;
    final a=allDecks[pair%allDecks.length];
    final offset=1+(pair~/allDecks.length)*106%(allDecks.length-1);
    final b=mirror?a:allDecks[(pair+offset)%allDecks.length];
    final matchSeed=random.nextInt(1<<31);
    final pairOutcomes=<bool>[];
    for(final aStarts in [true,false]){
      final m=ArenaMatch(humanStarts:aStarts,random:Random(matchSeed),playerDeck:a,botDeck:b,difficulty:difficulty);
      final uses={for(final p in ArenaParticipant.values)p:{for(final i in ArenaItem.values)i:0}};
      final direct={for(final p in ArenaParticipant.values)p:{for(final i in ArenaItem.values)i:0}};
      final firstItem={for(final p in ArenaParticipant.values)p:<ArenaItem,int>{}};
      final firstUse=<ArenaParticipant,int>{};
      final openEnergy=<ArenaParticipant,int>{},openScore=<ArenaParticipant,int>{};
      var actions=0,maxTile=0,turns=0;
      String? failure;
      void checkBoard(){
        for(final v in m.board.expand((r)=>r)){
          if(v<0||(v!=0&&(v<2||(v&(v-1))!=0)))throw StateError('Invalid tile: $v');
          if(v>maxTile)maxTile=v;
        }
        for(final p in ArenaParticipant.values){
          if(m.energy[p]!<0||m.milestoneEnergy[p]!>ArenaMatch.bonusEnergyCap||
              m.earnedEnergy[p]! - m.spentEnergy[p]! != m.energy[p]){
            throw StateError('Energy accounting violated for ${p.name}');
          }
        }
        if(m.playerScore<0||m.botScore<0)throw StateError('Negative score');
      }
      try{
        checkBoard();
        while(!m.matchFinished){
          if(m.round>40||turns>=80){failure='overtime guard';break;}
          final p=m.activeParticipant;
          var turnActions=0;
          while(m.movesRemaining>0){
            if(++turnActions>80){failure='action guard';break;}
            final action=m.botEquipmentAction(selfPlay:true);
            if(action!=null){
              final previous=m.activeScore;
              if(!m.activate(action.item,cells:action.cells))throw StateError('Bot chose illegal equipment');
              uses[p]![action.item]=uses[p]![action.item]!+1;
              direct[p]![action.item]=direct[p]![action.item]!+m.activeScore-previous;
              firstItem[p]!.putIfAbsent(action.item,()=>m.round);
              if(!action.item.isPower)firstUse.putIfAbsent(p,()=>m.round);
            }else{
              final direction=m.bestBotMove();
              if(direction==null)break;
              if(!m.move(direction).moved)throw StateError('Bot chose illegal movement');
            }
            actions++;checkBoard();
          }
          if(failure!=null)break;
          if(m.round==1){openEnergy[p]=m.earnedEnergy[p]!;openScore[p]=m.activeScore;}
          m.endTurn();turns++;checkBoard();
        }
      }catch(e){failure=e.toString();}
      final row=<String,Object?>{'pair':pair,'seed':matchSeed,'mirror':mirror,'aStarts':aStarts,
        'deckA':a.encode(),'deckB':b.encode(),'scoreA':m.playerScore,'scoreB':m.botScore,
        'energyA':m.earnedEnergy[ArenaParticipant.player],'energyB':m.earnedEnergy[ArenaParticipant.bot],
        'spentA':m.spentEnergy[ArenaParticipant.player],'spentB':m.spentEnergy[ArenaParticipant.bot],
        'openingEnergyA':openEnergy[ArenaParticipant.player],'openingEnergyB':openEnergy[ArenaParticipant.bot],
        'openingScoreA':openScore[ArenaParticipant.player],'openingScoreB':openScore[ArenaParticipant.bot],
        'usesA':uses[ArenaParticipant.player]!.map((i,n)=>MapEntry(i.name,n)),
        'usesB':uses[ArenaParticipant.bot]!.map((i,n)=>MapEntry(i.name,n)),
        'round':m.round,'highestTile':maxTile,'actions':actions,'failure':failure};
      details.add(row);
      if(failure!=null||!m.matchFinished){failures.add(row);continue;}
      completed++;if(mirror){mirrorCompleted++;}else{crossCompleted++;}
      if(m.overtime)overtime++;
      maxRound=max(maxRound,m.round);
      final biggestScore=max(m.playerScore,m.botScore);
      if(biggestScore>=100000)over100k++;
      if(biggestScore>=1000000)over1m++;
      highestTiles.add(maxTile);scores.addAll([m.playerScore,m.botScore]);
      margins.add((m.playerScore-m.botScore).abs());actionCounts.add(actions);
      final starterWon=aStarts?m.playerScore>m.botScore:m.botScore>m.playerScore;
      pairOutcomes.add(starterWon);
      final starting=m.startingParticipant;
      final other=starting==ArenaParticipant.player?ArenaParticipant.bot:ArenaParticipant.player;
      openingGaps.add(openEnergy[starting]!-openEnergy[other]!);
      for(final p in ArenaParticipant.values){
        final isA=p==ArenaParticipant.player;
        final points=isA?m.playerScore:m.botScore;
        final won=isA?m.playerScore>m.botScore:m.botScore>m.playerScore;
        final started=p==starting;
        void add(Stats stat)=>stat.add(won:won,started:started,points:points,
          gained:m.earnedEnergy[p]!,paid:m.spentEnergy[p]!,milestones:m.milestoneEnergy[p]!,
          abilityUses:m.abilitiesUsed[p]!,powerUses:m.usedPowers[p]!.length,
          openEnergy:openEnergy[p]!,openScore:openScore[p]!,
          remaining:m.energy[p]!,firstUse:firstUse[p]);
        add(started?starter:second);
        add(deckStats[m.deck(p).encode()]!);
        if(started)add(mirror?mirrorStarter:crossStarter);
        for(final item in m.deck(p).items){
          final n=uses[p]![item]!;
          itemStats[item]!.add(n,won,direct[p]![item]!,n*item.cost,firstItem[p]![item]);
        }
      }
    }
    if(pairOutcomes.length==2){
      fullPairs++;
      if(pairOutcomes.every((x)=>x)){starterSweep++;}
      else if(pairOutcomes.every((x)=>!x)){secondSweep++;}
      else {splitPairs++;}
    }
    if((pair+1)%10==0||pair+1==pairCount){
      stdout.writeln('Matches: ${(pair+1)*2}/$count | completed=$completed | failed=${failures.length} | ${clock.elapsed.inSeconds}s');
    }
  }
  scores.sort();highestTiles.sort();margins.sort();openingGaps.sort();actionCounts.sort();
  final deckRows=deckStats.entries.where((e)=>e.value.games>0).map((e)=>{'deck':e.key,...e.value.json()}).toList()
    ..sort((a,b)=>(b['winRate'] as num).compareTo(a['winRate'] as num));
  final report=<String,Object?>{
    'configuration':{'requestedMatches':count,'seed':seed,'difficulty':difficulty.name,
      'bonusEnergyCap':ArenaMatch.bonusEnergyCap,'turnClockSimulated':false,
      'deckCombinations':allDecks.length,'pairedStarts':true,'maxRoundsGuard':40,'maxActionsPerTurnGuard':80},
    'completedMatches':completed,'crossDeckMatches':crossCompleted,'mirrorMatches':mirrorCompleted,
    'overtimeMatches':overtime,'maxRound':maxRound,'failedMatches':failures.length,
    'pairedOutcomes':{'completedPairs':fullPairs,'starterWinsBoth':starterSweep,
      'secondWinsBoth':secondSweep,'split':splitPairs},
    'starter':starter.json(),'second':second.json(),
    'mirrorStarter':mirrorStarter.json(),'crossDeckStarter':crossStarter.json(),
    'openingEnergyGap':{'mean':openingGaps.isEmpty?0:openingGaps.reduce((a,b)=>a+b)/openingGaps.length,
      'median':percentile(openingGaps,.5),'p95':percentile(openingGaps,.95)},
    'extremes':{'scoreMedian':percentile(scores,.5),'scoreP95':percentile(scores,.95),
      'scoreMax':scores.isEmpty?0:scores.last,'marginP95':percentile(margins,.95),
      'tileP95':percentile(highestTiles,.95),'tileMax':highestTiles.isEmpty?0:highestTiles.last,
      'matchesWithScore100k':over100k,'matchesWithScore1m':over1m,'actionsP95':percentile(actionCounts,.95)},
    'items':{for(final i in ArenaItem.values)i.name:itemStats[i]!.json()},
    'decks':deckRows,'failures':failures,'matches':details};
  final output=File('build/arena_balance_report.json');
  output.parent.createSync(recursive:true);
  output.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(report));
  stdout.writeln('SUMMARY: ${jsonEncode({for(final e in report.entries)if(e.key!="matches"&&e.key!="decks"&&e.key!="failures")e.key:e.value})}');
  stdout.writeln('Report: ${output.absolute.path}');
  if(failures.isNotEmpty)exitCode=1;
}
