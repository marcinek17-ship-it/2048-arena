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
  static const int fusionMax=32, overchargeCap=80, bonusScoreStep=200, bonusEnergy=4;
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

    final bonus=min(result.scoreDelta~/2,overchargeCap)*overcharges[activeParticipant]!;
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
    final steps=activeScore~/bonusScoreStep;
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
      case ArenaItem.reactor: return chosen.isEmpty ? value>0&&board.expand((r)=>r).where((v)=>v==0).length>=4 : value==0;
      case ArenaItem.fusion:
        return value>0 && value<=fusionMax && (chosen.length.isEven || value==tile(chosen.last));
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
  double _future(List<List<int>> grid,int depth) {
    if(depth<=0) return 0;
    double best=0;
    for(final d in _directions) {
      final copy=grid.map((r)=>List<int>.of(r)).toList();
      final result=_applyMove(copy,d);
      if(!result.moved) continue;
      final v=result.scoreDelta+0.65*_future(copy,depth-1);
      if(v>best) best=v;
    }
    return best;
  }

  /// Heuristic, never samples the live random generator for future tile spawns.
  ArenaBotAction? botEquipmentAction() {
    if(isHumanTurn || matchFinished || movesRemaining<=0) return null;
    final depth=difficulty==ArenaDifficulty.hard?min(3,movesRemaining):1;
    final baseline=_future(board,depth);
    final choices=<ArenaBotAction>[];
    final occupied=List.generate(49,(i)=>i).where((i)=>tile(i)>0).toList();
    final empty=List.generate(49,(i)=>i).where((i)=>tile(i)==0).toList();
    for(final item in botDeck.items.where(available)) {
      if(item==ArenaItem.extraMove && movesRemaining<=2 && baseline>10) choices.add(ArenaBotAction(item,[],baseline*.45-8));
      if(item==ArenaItem.overcharge && overcharges[activeParticipant]==0 && baseline>50) choices.add(ArenaBotAction(item,[],min(baseline*.5,80.0)-12));
      if(item==ArenaItem.fusion) {
        final pairs=<int>[];
        for(final c in occupied) {
          if(pairs.contains(c)||tile(c)>fusionMax) continue;
          final matches=occupied.where((i)=>i!=c&&!pairs.contains(i)&&tile(i)==tile(c));
          final other=matches.isEmpty?null:matches.first;
          if(other!=null) pairs.addAll([c,other]);
          if(pairs.length==4) break;
        }
        if(pairs.length==4) choices.add(ArenaBotAction(item,pairs,(tile(pairs[0])+tile(pairs[2]))*2.0-10));
      }
      if(item==ArenaItem.reactor && empty.length>=4) {
        final sources=List<int>.of(occupied)..sort((a,b)=>tile(b).compareTo(tile(a)));
        final seen=<int>{};
        for(final source in sources){
          final value=tile(source);
          if(!seen.add(value))continue;
          final ranked=List<int>.of(empty)..sort((a,b)=>_nearValue(b,value).compareTo(_nearValue(a,value)));
          final candidates=<List<int>>[ranked.take(4).toList()];
          // Also compare four free cells in one row or column when possible.
          for(var line=0;line<7;line++){
            final row=empty.where((c)=>c~/7==line).take(4).toList();
            final col=empty.where((c)=>c%7==line).take(4).toList();
            if(row.length==4)candidates.add(row);
            if(col.length==4)candidates.add(col);
          }
          for(final spots in candidates){
            final cells=[source,...spots];
            choices.add(ArenaBotAction(item,cells,_previewEquipment(item,cells,depth)-baseline-10));
          }
          if(seen.length>=4)break;
        }
      }
      if(item==ArenaItem.amplify||item==ArenaItem.degrade) {
        final legal=occupied.where((c)=>validTarget(item,[],c)).toList();
        if(legal.length>=2){
          // Rank single-cell prospects first, then compare a bounded set of pairs.
          final ranked=legal.map((c)=>(cell:c,score:_previewEquipment(item,[c],1))).toList()
            ..sort((a,b)=>b.score.compareTo(a.score));
          final candidates=ranked.take(6).map((e)=>e.cell).toList();
          for(var a=0;a<candidates.length-1;a++){
            for(var b=a+1;b<candidates.length;b++){
              final cells=[candidates[a],candidates[b]];
              choices.add(ArenaBotAction(item,cells,_previewEquipment(item,cells,depth)-baseline-12));
            }
          }
        }
      }
      if(item==ArenaItem.explosion || item==ArenaItem.hammer || item==ArenaItem.reduce) {
        for(final c in occupied) {
          if(!validTarget(item,[],c)) continue;
          final denial=movesRemaining==1 ? (tile(c)/4):0.0;
          choices.add(ArenaBotAction(item,[c],_previewEquipment(item,[c],depth)-baseline+denial-(item.isPower?5:12)));
        }
      }
      if(item==ArenaItem.swap || item==ArenaItem.relocate) {
        for(final a in occupied.take(18)) {
          for(final b in (item==ArenaItem.swap?occupied:empty).take(18)) {
            if(!validTarget(item,[a],b)) continue;
            choices.add(ArenaBotAction(item,[a,b],_previewEquipment(item,[a,b],1)-_future(board,1)-5));
          }
        }
      }
    }
    choices.sort((a,b)=>b.utility.compareTo(a.utility));
    final threshold=difficulty==ArenaDifficulty.easy?20:difficulty==ArenaDifficulty.normal?7:2;
    return choices.isNotEmpty && choices.first.utility>threshold ? choices.first:null;
  }

  int _nearValue(int c,int value)=>List.generate(49,(i)=>i).where((i)=>tile(i)==value&&((i~/7==c~/7)||(i%7==c%7))).length;

  double _previewEquipment(ArenaItem item,List<int> cells,int depth) {
    final copy=board.map((r)=>List<int>.of(r)).toList();
    int get(int c)=>copy[c~/7][c%7];
    void put(int c,int v)=>copy[c~/7][c%7]=v;
    switch(item) {
      case ArenaItem.explosion:
        for(var i=0;i<49;i++) {if((i~/7-cells.first~/7).abs()<=1&&(i%7-cells.first%7).abs()<=1) put(i,0);}
      case ArenaItem.hammer: put(cells.first,0);
      case ArenaItem.reduce: put(cells.first,get(cells.first)~/2);
      case ArenaItem.swap: final a=get(cells[0]);put(cells[0],get(cells[1]));put(cells[1],a);
      case ArenaItem.relocate: put(cells[1],get(cells[0]));put(cells[0],0);
      case ArenaItem.reactor: final value=get(cells.first);for(final c in cells.skip(1)) {put(c,value);}
      case ArenaItem.amplify: for(final c in cells) {put(c,get(c)*2);}
      case ArenaItem.degrade: for(final c in cells) {put(c,get(c)~/2);}
      default: break;
    }
    return _future(copy,depth);
  }

  String? bestBotMove() {
    const directions = _directions;
    final legal=<String>[];
    String? bestDirection;
    var bestValue = -1;

    for (final direction in directions) {
      final preview = board.map((row) => List<int>.from(row)).toList();
      final result = _applyMove(preview, direction);
      if (!result.moved) continue;
      legal.add(direction);

      final emptyCells =
          preview.expand((row) => row).where((value) => value == 0).length;
      final highestTile = preview.expand((row) => row).fold<int>(0, max);
      final lookahead=difficulty==ArenaDifficulty.hard ? _future(preview,min(2,movesRemaining-1)) : 0.0;
      final value = result.scoreDelta * 100 + emptyCells * 5 + highestTile + (lookahead*75).round();
      if (value > bestValue || (value == bestValue && _random.nextBool())) {
        bestValue = value;
        bestDirection = direction;
      }
    }
    if(difficulty==ArenaDifficulty.easy && legal.isNotEmpty && _random.nextDouble()<.25) return legal[_random.nextInt(legal.length)];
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
