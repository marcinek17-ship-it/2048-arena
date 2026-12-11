import 'dart:math';
import 'arena_equipment.dart';
export 'arena_equipment.dart';

enum ArenaParticipant { player, bot }

/// Source and destination refer to row-major cells on the shared 7×7 board.
class ArenaTileMotion {
  const ArenaTileMotion(this.from,this.to,this.value);
  final int from,to,value;
}

class ArenaMoveResult {
  final bool moved;
  final int scoreDelta;
  final int merges;
  final List<ArenaTileMotion> motions;
  final int? spawnedCell;
  const ArenaMoveResult({required this.moved, required this.scoreDelta, this.merges=0,
    this.motions=const [],this.spawnedCell});
}

/// Local Classic arena engine. Equipment, energy and score are match-scoped.
class ArenaMatch {
  static const int boardSize = 7;
  static const int initialTiles = 24;
  static int tileTargetForRound(int round)=>round<=3?24:round<=6?26:28;
  int get turnStartTileTarget=>tileTargetForRound(round);
  static const int roundsPerMatch = 10;
  static const int movesPerTurn = 3;

  final Random _random;
  late List<List<int>> board;
  late ArenaParticipant startingParticipant;
  late ArenaParticipant activeParticipant;

  final ArenaDeck playerDeck, botDeck;
  final ArenaDifficulty difficulty;
  final Map<ArenaParticipant,int> energy = {for(final p in ArenaParticipant.values) p:0};
  final Map<ArenaParticipant,int> overcharges = {for(final p in ArenaParticipant.values) p:0};
  final Map<ArenaParticipant,Set<ArenaItem>> usedPowers = {for(final p in ArenaParticipant.values) p:<ArenaItem>{}};
  int get activeEnergy => energy[activeParticipant]!;
  ArenaDeck deck(ArenaParticipant p) => p==ArenaParticipant.player ? playerDeck : botDeck;
  bool get overtime => round > roundsPerMatch;
  static const int energyPerMerge=1;
  static const int bonusScoreStep=200, bonusEnergy=4, bonusEnergyCap=20;
  final Map<ArenaParticipant,int> earnedEnergy={for(final p in ArenaParticipant.values)p:0};
  final Map<ArenaParticipant,int> milestoneEnergy={for(final p in ArenaParticipant.values)p:0};
  final Map<ArenaParticipant,int> spentEnergy={for(final p in ArenaParticipant.values)p:0};
  final Map<ArenaParticipant,int> abilitiesUsed={for(final p in ArenaParticipant.values)p:0};
  final Map<ArenaParticipant,int> _paidScoreSteps={for(final p in ArenaParticipant.values)p:0};
  void _gainEnergy(int amount){
    energy[activeParticipant]=activeEnergy+amount;
    earnedEnergy[activeParticipant]=earnedEnergy[activeParticipant]!+amount;
  }
  List<int> lastTurnSpawns=[];
  int playerScore = 0;
  int botScore = 0;
  int round = 1;
  int movesRemaining = movesPerTurn;
  bool matchFinished = false;
  ArenaParticipant? forfeitedBy;

  ArenaMatch({required bool humanStarts, Random? random, ArenaDeck? playerDeck, ArenaDeck? botDeck,
      this.difficulty=ArenaDifficulty.normal})
      : _random = random ?? Random(), playerDeck=playerDeck??ArenaDeck.standard(),
        botDeck=botDeck??ArenaDeck.preset(1) {
    startingParticipant =
        humanStarts ? ArenaParticipant.player : ArenaParticipant.bot;
    activeParticipant = startingParticipant;
    board = List.generate(boardSize, (_) => List.filled(boardSize, 0));
    _addInitialTiles();
  }

  bool get isHumanTurn => activeParticipant == ArenaParticipant.player;

  int get activeScore => isHumanTurn ? playerScore : botScore;

  ArenaMoveResult move(String direction) {
    if (matchFinished || movesRemaining <= 0) {
      return const ArenaMoveResult(moved: false, scoreDelta: 0);
    }

    final result = _applyMove(board, direction, trace:true);
    if (!result.moved) return result;

    final bonus=(result.scoreDelta~/2)*overcharges[activeParticipant]!;
    overcharges[activeParticipant]=0;
    _score(result.scoreDelta+bonus);
    _gainEnergy(result.merges*energyPerMerge);
    final spawned=_addRandomTile();
    movesRemaining--;
    return ArenaMoveResult(moved:true,scoreDelta:result.scoreDelta+bonus,merges:result.merges,motions:result.motions,spawnedCell:spawned);
  }

  /// Ends the current participant's turn. A round is completed after both
  /// participants have had one turn.
  void endTurn() {
    if (matchFinished) return;

    lastTurnSpawns=[];
    overcharges[activeParticipant]=0;
    if (activeParticipant == startingParticipant) {
      activeParticipant = _otherParticipant(activeParticipant);
      movesRemaining = movesPerTurn;
      _refillBoardForTurn();
      return;
    }

    if (round >= roundsPerMatch && playerScore != botScore) {
      matchFinished = true;
      movesRemaining = 0;
      return;
    }

    round++;
    activeParticipant = startingParticipant;
    movesRemaining = movesPerTurn;
    _refillBoardForTurn();
  }

  void forfeit(ArenaParticipant participant) {
    if (matchFinished) return;
    forfeitedBy = participant;
    matchFinished = true;
    movesRemaining = 0;
  }

  void _score(int points) {
    if(isHumanTurn) { playerScore+=points; } else { botScore+=points; }
    final steps=min(activeScore~/bonusScoreStep,bonusEnergyCap~/bonusEnergy);
    final newSteps=steps-_paidScoreSteps[activeParticipant]!;
    if(newSteps>0){
      _paidScoreSteps[activeParticipant]=steps;
      final reward=newSteps*bonusEnergy;
      milestoneEnergy[activeParticipant]=milestoneEnergy[activeParticipant]!+reward;
      _gainEnergy(reward);
    }
  }

  int tile(int cell)=>board[cell~/boardSize][cell%boardSize];
  void _put(int cell,int value)=>board[cell~/boardSize][cell%boardSize]=value;
  bool available(ArenaItem item) => !matchFinished && movesRemaining>0 &&
      deck(activeParticipant).items.contains(item) &&
      (item.isPower ? !usedPowers[activeParticipant]!.contains(item) : activeEnergy>=item.cost);

  bool validTarget(ArenaItem item,List<int> chosen,int cell) {
    if(!available(item) || cell<0 || cell>=49 || chosen.contains(cell) || chosen.length>=item.targetCount) return false;
    final value=tile(cell);
    switch(item) {
      case ArenaItem.explosion:
        return List.generate(49,(i)=>i).any((i)=>tile(i)>0 && (i~/7-cell~/7).abs()<=1 && (i%7-cell%7).abs()<=1);
      case ArenaItem.hammer: return value>0;
      case ArenaItem.reduce: return value>2;
      case ArenaItem.swap: return value>0 && (chosen.isEmpty || value!=tile(chosen.first));
      case ArenaItem.relocate: return chosen.isEmpty ? value>0 : value==0;
      case ArenaItem.reactor: return chosen.isEmpty ? value>0&&board.expand((r)=>r).where((v)=>v==0).length>=2 : value==0;
      case ArenaItem.fusion:
        return value>0 && (chosen.length.isEven || value==tile(chosen.last));
      case ArenaItem.amplify: return value>=2;
      case ArenaItem.degrade: return value>2;
      default: return false;
    }
  }

  /// All targets are validated before mutating the board or charging anything.
  bool activate(ArenaItem item,{List<int> cells=const []}) {
    if(!available(item)||cells.length!=item.targetCount) return false;
    for(var i=0;i<cells.length;i++) {
      if(!validTarget(item,cells.sublist(0,i),cells[i])) return false;
    }
    switch(item) {
      case ArenaItem.extraMove: movesRemaining++;
      case ArenaItem.overcharge: overcharges[activeParticipant]=overcharges[activeParticipant]!+1;
      case ArenaItem.explosion:
        final c=cells.first;
        for(var i=0;i<49;i++) {if((i~/7-c~/7).abs()<=1 && (i%7-c%7).abs()<=1) _put(i,0);}
      case ArenaItem.fusion:
        for(var i=0;i<4;i+=2) {final value=tile(cells[i])*2; _put(cells[i],0); _put(cells[i+1],value); _score(value);}
      case ArenaItem.reactor:
        final source=tile(cells.first);
        for(final c in cells.skip(1)) {_put(c,source);}
      case ArenaItem.amplify:
        for(final c in cells) {_put(c,tile(c)*2);}
      case ArenaItem.degrade:
        for(final c in cells) {_put(c,tile(c)~/2);}
      case ArenaItem.hammer: _put(cells.first,0);
      case ArenaItem.swap:
        final a=tile(cells[0]); _put(cells[0],tile(cells[1])); _put(cells[1],a);
      case ArenaItem.relocate:
        _put(cells[1],tile(cells[0])); _put(cells[0],0);
      case ArenaItem.reduce: _put(cells.first,tile(cells.first)~/2);
    }
    if(item.isPower) {usedPowers[activeParticipant]!.add(item);}
    else {
      energy[activeParticipant]=activeEnergy-item.cost;
      spentEnergy[activeParticipant]=spentEnergy[activeParticipant]!+item.cost;
      abilitiesUsed[activeParticipant]=abilitiesUsed[activeParticipant]!+1;
    }
    return true;
  }

  static const _directions=['up','left','right','down'];

  static List<List<int>> _copy(List<List<int>> grid)=>grid.map((r)=>List<int>.of(r)).toList();

  double _bestImmediate(List<List<int>> grid){
    var best=0;
    for(final d in _directions){
      final result=_applyMove(_copy(grid),d);
      if(result.moved)best=max(best,result.scoreDelta);
    }
    return best.toDouble();
  }

  /// Deterministic lookahead on copies: scores our remaining moves and discounts
  /// the opponent's next opportunity when our simulated turn actually ends.
  /// Random tile generation is never advanced by a preview.
  double _plan(List<List<int>> grid,int depth,int remaining,{int charges=0}){
    if(depth<=0||remaining<=0){
      if(remaining<=0 && difficulty!=ArenaDifficulty.easy){
        return -_bestImmediate(grid)*(difficulty==ArenaDifficulty.hard ? 0.65:.40);
      }
      return 0;
    }
    double? best;
    for(final d in _directions){
      final next=_copy(grid);
      final result=_applyMove(next,d);
      if(!result.moved)continue;
      final points=result.scoreDelta+(result.scoreDelta~/2)*charges;
      final value=points.toDouble()+result.merges*.8+
        .88*_plan(next,depth-1,remaining-1);
      if(best==null||value>best)best=value;
    }
    return best??(difficulty==ArenaDifficulty.easy?0.0:-_bestImmediate(grid)*.5);
  }

  /// Energy is valuable even if a card can already be activated.
  /// Demand more benefit for spending early; relax the reserve near the end.
  double _spendPenalty(ArenaItem item){
    final early=round<=3;
    final late=round>=roundsPerMatch;
    if(item.isPower){
      return late?5.0:early?38.0:22.0;
    }
    final factor=late ? 0.85:early?3.0:2.1;
    final reserve=activeEnergy-item.cost;
    final opponentScore=isHumanTurn?botScore:playerScore;
    final behind=opponentScore>activeScore+200;
    final margin=reserve<12&&!late?12.0:0.0;
    return item.cost*factor+margin-(behind&&!early?8.0:0.0);
  }

  /// Cheap deterministic preselection keeps the deeper evaluation bounded.
  /// This is a heuristic, not a perfect opponent model.
  ArenaBotAction? botEquipmentAction({bool selfPlay=false}) {
    if((isHumanTurn&&!selfPlay) || matchFinished || movesRemaining<=0) return null;
    final depth=difficulty==ArenaDifficulty.easy?1:min(2,movesRemaining);
    final charges=overcharges[activeParticipant]!;
    final baseline=_plan(board,depth,movesRemaining,charges:charges);
    final choices=<ArenaBotAction>[];
    final occupied=List.generate(49,(i)=>i).where((i)=>tile(i)>0).toList();
    final empty=List.generate(49,(i)=>i).where((i)=>tile(i)==0).toList();

    void evaluate(ArenaItem item,List<int> cells,{double minimumGain=0}){
      if(cells.length!=item.targetCount)return;
      for(var i=0;i<cells.length;i++){
        if(!validTarget(item,cells.sublist(0,i),cells[i]))return;
      }
      final penalty=_spendPenalty(item);
      final preview=_equipmentPreview(item,cells);
      final remaining=movesRemaining+(item==ArenaItem.extraMove?1:0);
      final newCharges=charges+(item==ArenaItem.overcharge?1:0);
      final previewDepth=item==ArenaItem.extraMove?min(depth+1,remaining):depth;
      final value=preview.points+_plan(preview.grid,previewDepth,remaining,charges:newCharges)-baseline;
      if(value<minimumGain)return;
      choices.add(ArenaBotAction(item,cells,value-penalty));
    }

    for(final item in deck(activeParticipant).items.where(available)) {
      if(item==ArenaItem.extraMove){
        // Compare equal lookahead horizons except for the genuinely extra move.
        // Early in a long turn, wait until we can see the value of the added move.
        if(movesRemaining<=2 && (difficulty!=ArenaDifficulty.easy||movesRemaining==1))evaluate(item,[]);
      }
      if(item==ArenaItem.overcharge){
        // One charge at a time for the bot; the human stacking rule is unchanged.
        if(charges==0)evaluate(item,[]);
      }
      if(item==ArenaItem.fusion){
        final groups=<int,List<int>>{};
        for(final c in occupied){(groups[tile(c)]??=<int>[]).add(c);}
        final values=groups.keys.toList()..sort((a,b)=>b.compareTo(a));
        final pairs=<List<int>>[];
        for(final value in values){
          final cells=groups[value]!;
          for(var i=0;i+1<cells.length;i+=2){
            pairs.add([cells[i],cells[i+1]]);
            if(pairs.length>=5)break;
          }
          if(pairs.length>=5)break;
        }
        for(var a=0;a<pairs.length-1;a++){
          for(var b=a+1;b<pairs.length;b++){
            final gain=2*(tile(pairs[a][0])+tile(pairs[b][0]));
            // No wasting 24 energy for two pairs of twos, even late in a match.
            if(gain<(round<=6?48:32))continue;
            for(final reverseA in [false,true]){
              for(final reverseB in [false,true]){
                final first=reverseA?pairs[a].reversed:pairs[a];
                final second=reverseB?pairs[b].reversed:pairs[b];
                evaluate(item,[...first,...second]);
              }
            }
          }
        }
      }
      if(item==ArenaItem.reactor && empty.length>=2){
        final sources=List<int>.of(occupied)..sort((a,b)=>tile(b).compareTo(tile(a)));
        final seen=<int>{};
        for(final source in sources){
          final value=tile(source);
          if(!seen.add(value))continue;
          if(value<(round<=3?16:8))continue;
          // Rank all legal empty pairs by next-move score, then evaluate the best few.
          final ranked=<({List<int> cells,double score})>[];
          for(var a=0;a<empty.length-1;a++){
            for(var b=a+1;b<empty.length;b++){
              final cells=[source,empty[a],empty[b]];
              final preview=_equipmentPreview(item,cells);
              ranked.add((cells:cells,score:_bestImmediate(preview.grid)));
            }
          }
          ranked.sort((a,b)=>b.score.compareTo(a.score));
          for(final candidate in ranked.take(difficulty==ArenaDifficulty.hard?5:3)){
            evaluate(item,candidate.cells);
          }
          if(seen.length>=3)break;
        }
      }
      if(item==ArenaItem.amplify||item==ArenaItem.degrade){
        final legal=occupied.where((c)=>validTarget(item,[],c)).toList();
        if(legal.length>=2){
          final ranked=legal.map((c)=>(cell:c,score:_bestImmediate(_equipmentPreview(item,[c]).grid))).toList()
            ..sort((a,b)=>b.score.compareTo(a.score));
          final candidates=ranked.take(7).map((e)=>e.cell).toList();
          for(var a=0;a<candidates.length-1;a++){
            for(var b=a+1;b<candidates.length;b++){
              evaluate(item,[candidates[a],candidates[b]]);
            }
          }
        }
      }
      if(item==ArenaItem.explosion || item==ArenaItem.hammer || item==ArenaItem.reduce){
        // The last move's plan explicitly weighs opponent scoring opportunities.
        final candidates=item==ArenaItem.explosion?List.generate(49,(i)=>i):occupied;
        for(final c in candidates){if(validTarget(item,[],c))evaluate(item,[c]);}
      }
      if(item==ArenaItem.swap || item==ArenaItem.relocate){
        final ranked=<({List<int> cells,double score})>[];
        for(final a in occupied){
          for(final b in item==ArenaItem.swap?occupied:empty){
            if(item==ArenaItem.swap&&b<=a)continue;
            if(!validTarget(item,[a],b))continue;
            final cells=[a,b];
            final next=_equipmentPreview(item,cells).grid;
            ranked.add((cells:cells,score:_plan(next,1,movesRemaining,charges:charges)));
          }
        }
        ranked.sort((a,b)=>b.score.compareTo(a.score));
        for(final candidate in ranked.take(difficulty==ArenaDifficulty.hard?8:4)){
          evaluate(item,candidate.cells);
        }
      }
    }
    choices.sort((a,b)=>b.utility.compareTo(a.utility));
    final threshold=difficulty==ArenaDifficulty.easy?18.0:difficulty==ArenaDifficulty.normal?8.0:3.0;
    return choices.isNotEmpty&&choices.first.utility>threshold?choices.first:null;
  }

  ({List<List<int>> grid,int points}) _equipmentPreview(ArenaItem item,List<int> cells){
    final copy=_copy(board);
    var points=0;
    int get(int c)=>copy[c~/7][c%7];
    void put(int c,int v)=>copy[c~/7][c%7]=v;
    switch(item){
      case ArenaItem.explosion:
        for(var i=0;i<49;i++){if((i~/7-cells.first~/7).abs()<=1&&(i%7-cells.first%7).abs()<=1)put(i,0);}
      case ArenaItem.hammer: put(cells.first,0);
      case ArenaItem.reduce: put(cells.first,get(cells.first)~/2);
      case ArenaItem.swap: final a=get(cells[0]);put(cells[0],get(cells[1]));put(cells[1],a);
      case ArenaItem.relocate: put(cells[1],get(cells[0]));put(cells[0],0);
      case ArenaItem.reactor: final value=get(cells.first);for(final c in cells.skip(1)){put(c,value);}
      case ArenaItem.amplify: for(final c in cells){put(c,get(c)*2);}
      case ArenaItem.degrade: for(final c in cells){put(c,get(c)~/2);}
      case ArenaItem.fusion:
        for(var i=0;i<cells.length;i+=2){
          final value=get(cells[i])*2;put(cells[i],0);put(cells[i+1],value);points+=value;
        }
      default: break;
    }
    return (grid:copy,points:points);
  }

  String? bestBotMove(){
    final legal=<String>[];
    String? bestDirection;
    double? bestValue;
    final depth=difficulty==ArenaDifficulty.hard?min(3,movesRemaining):difficulty==ArenaDifficulty.normal?min(2,movesRemaining):1;
    final charges=overcharges[activeParticipant]!;
    for(final direction in _directions){
      final preview=_copy(board);
      final result=_applyMove(preview,direction);
      if(!result.moved)continue;
      legal.add(direction);
      final points=result.scoreDelta+(result.scoreDelta~/2)*charges;
      final value=points.toDouble()+result.merges*.8+
        .88*_plan(preview,depth-1,movesRemaining-1);
      if(bestValue==null||value>bestValue||(value==bestValue&&_random.nextBool())){
        bestValue=value;bestDirection=direction;
      }
    }
    if(difficulty==ArenaDifficulty.easy&&legal.isNotEmpty&&_random.nextDouble()<.25)return legal[_random.nextInt(legal.length)];
    return bestDirection;
  }

  void _addInitialTiles() {
    for (var index = 0; index < initialTiles; index++) {
      final c=_addRandomTile(alwaysTwo: true);
      if(c!=null)lastTurnSpawns.add(c);
    }
  }

  void _refillBoardForTurn() {
    final occupied =
        board.expand((row) => row).where((tile) => tile != 0).length;
    for (var count = occupied; count < turnStartTileTarget; count++) {
      final c=_addRandomTile();
      if(c!=null)lastTurnSpawns.add(c);
    }
  }

  int? _addRandomTile({bool alwaysTwo = false}) {
    final emptyCells = <Point<int>>[];
    for (var row = 0; row < boardSize; row++) {
      for (var column = 0; column < boardSize; column++) {
        if (board[row][column] == 0) {
          emptyCells.add(Point(column, row));
        }
      }
    }
    if (emptyCells.isEmpty) return null;

    final cell = emptyCells[_random.nextInt(emptyCells.length)];
    board[cell.y][cell.x] = alwaysTwo ? 2 : _newTileValue();
    return cell.y*boardSize+cell.x;
  }

  int _newTileValue() {
    if (round <= 3) return 2;
    final roll = _random.nextDouble();
    if (round <= 6) return roll < 0.75 ? 2 : 4;
    if (roll < 0.55) return 2;
    if (roll < 0.90) return 4;
    return 8;
  }

  static ArenaParticipant _otherParticipant(ArenaParticipant participant) =>
      participant == ArenaParticipant.player
          ? ArenaParticipant.bot
          : ArenaParticipant.player;

  static ArenaMoveResult _applyMove(List<List<int>> grid, String direction,{bool trace=false}) {
    var moved = false;
    var scoreDelta = 0;
    var merges = 0;
    final motions=<ArenaTileMotion>[];

    void updateLine(List<int> original,List<int> indices, void Function(List<int>) apply) {
      final merged = _mergeLine(original,indices,trace?motions:null);
      if (!_sameLine(original, merged.values)) {
        moved = true;
        scoreDelta += merged.scoreDelta;
        merges += merged.merges;
        apply(merged.values);
      }
    }

    switch (direction) {
      case 'left':
        for (var row = 0; row < boardSize; row++) {
          final original = List<int>.from(grid[row]);
          updateLine(original,List.generate(boardSize,(i)=>row*boardSize+i), (line) => grid[row] = line);
        }
        break;
      case 'right':
        for (var row = 0; row < boardSize; row++) {
          final original = grid[row].reversed.toList();
          updateLine(original,List.generate(boardSize,(i)=>row*boardSize+boardSize-1-i), (line) => grid[row] = line.reversed.toList());
        }
        break;
      case 'up':
        for (var column = 0; column < boardSize; column++) {
          final original = List.generate(boardSize, (row) => grid[row][column]);
          updateLine(original,List.generate(boardSize,(i)=>i*boardSize+column), (line) {
            for (var row = 0; row < boardSize; row++) {
              grid[row][column] = line[row];
            }
          });
        }
        break;
      case 'down':
        for (var column = 0; column < boardSize; column++) {
          final original = List.generate(
            boardSize,
            (row) => grid[row][column],
          ).reversed.toList();
          updateLine(original,List.generate(boardSize,(i)=>(boardSize-1-i)*boardSize+column), (line) {
            final restored = line.reversed.toList();
            for (var row = 0; row < boardSize; row++) {
              grid[row][column] = restored[row];
            }
          });
        }
        break;
      default:
        return const ArenaMoveResult(moved: false, scoreDelta: 0);
    }

    return ArenaMoveResult(moved: moved, scoreDelta: scoreDelta, merges:merges,motions:List.unmodifiable(motions));
  }

  static _MergedLine _mergeLine(List<int> line,List<int> indices,List<ArenaTileMotion>? motions) {
    final occupied=List.generate(line.length,(i)=>i).where((i)=>line[i]!=0).toList();
    final compact = occupied.map((i)=>line[i]).toList();
    final output = <int>[];
    var scoreDelta = 0;
    var merges = 0;

    for (var index = 0; index < compact.length; index++) {
      final destination=indices[output.length];
      motions?.add(ArenaTileMotion(indices[occupied[index]],destination,compact[index]));
      if (index + 1 < compact.length && compact[index] == compact[index + 1]) {
        motions?.add(ArenaTileMotion(indices[occupied[index+1]],destination,compact[index+1]));
        final mergedValue = compact[index] * 2;
        output.add(mergedValue);
        scoreDelta += mergedValue;
        merges++;
        index++;
      } else {
        output.add(compact[index]);
      }
    }
    while (output.length < boardSize) {
      output.add(0);
    }
    return _MergedLine(output, scoreDelta, merges);
  }

  static bool _sameLine(List<int> first, List<int> second) {
    if (first.length != second.length) return false;
    for (var index = 0; index < first.length; index++) {
      if (first[index] != second[index]) return false;
    }
    return true;
  }
}

class _MergedLine {
  final List<int> values;
  final int scoreDelta;

  final int merges;
  const _MergedLine(this.values, this.scoreDelta, this.merges);
}

class ArenaBotAction {
 final ArenaItem item;
 final List<int> cells;
 final double utility;
 ArenaBotAction(this.item,this.cells,this.utility);
}
