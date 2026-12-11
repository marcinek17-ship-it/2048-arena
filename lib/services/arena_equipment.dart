enum ArenaDifficulty { easy, normal, hard }

enum ArenaItem {
  extraMove('Dodatkowy ruch','Extra move','ability_extra_move',20,'Dodaje ruch w tej turze.','Adds a move this turn.'),
  explosion('Eksplozja','Explosion','ability_explosion',24,'Niszczy kafelki w obszarze 3×3.','Destroys tiles in a 3×3 area.'),
  overcharge('Przeciążenie','Overcharge','ability_overcharge',26,'+50% punktów za następny ruch, do 80 za aktywację.','+50% points on next swipe, up to 80 per activation.'),
  fusion('Magnetyczna fuzja','Magnetic fusion','ability_magnetic_fusion',24,'Łączy dwie pary równych kafelków (maks. 32).','Merges two equal pairs (source max 32).'),
  reactor('Reaktor','Reactor','ability_reactor',30,'Wybierz kafelek i cztery puste pola. Tworzy cztery kopie bez usuwania źródła.','Select a tile and four empty cells. Creates four copies without removing the source.'),
  amplify('Amplifikacja','Amplification','ability_transmutation',25,'Podwaja dwa wybrane kafelki bez górnego limitu wartości.','Doubles two selected tiles with no upper gameplay limit.'),
  degrade('Degradacja','Degradation','ability_transmutation',25,'Dzieli dwa wybrane kafelki przez dwa (minimum 2).','Halves two selected tiles (minimum 2).'),
  hammer('Młotek','Hammer','power_hammer',0,'Niszczy jeden kafelek.','Destroys one tile.'),
  swap('Zamiana','Swap','power_swap',0,'Zamienia dwa różne kafelki miejscami.','Swaps two different tiles.'),
  relocate('Przeniesienie','Relocate','power_relocate',0,'Przenosi kafelek na puste pole.','Moves a tile to an empty cell.'),
  reduce('Redukcja','Reduce','power_reduce',0,'Dzieli wartość kafelka przez dwa (minimum 2).','Halves a tile (minimum 2).');

  const ArenaItem(this.pl,this.en,this.file,this.cost,this.descriptionPl,this.descriptionEn);
  final String pl,en,file,descriptionPl,descriptionEn;
  final int cost;
  bool get isPower => cost == 0;
  String get asset => 'assets/arena_ui/equipment/$file.png';
  String label(bool polish) => polish ? pl : en;
  String description(bool polish) => polish ? descriptionPl : descriptionEn;
  int get targetCount => switch(this) {
    extraMove || overcharge => 0,
    explosion || hammer || reduce => 1,
    swap || relocate || amplify || degrade => 2,
    fusion => 4,
    reactor => 5,
  };
}

class ArenaDeck {
  final List<ArenaItem> abilities,powers;
  ArenaDeck(List<ArenaItem> abilities,List<ArenaItem> powers)
    : abilities=List.unmodifiable(abilities),powers=List.unmodifiable(powers) {
    if (abilities.length != 3 || abilities.toSet().length != 3 ||
        abilities.any((x)=>x.isPower) || powers.length != 2 ||
        powers.toSet().length != 2 || powers.any((x)=>!x.isPower)) {
      throw ArgumentError('Deck must contain three distinct abilities and two distinct powers');
    }
  }
  static ArenaDeck standard() => ArenaDeck(
    [ArenaItem.extraMove,ArenaItem.explosion,ArenaItem.fusion],
    [ArenaItem.hammer,ArenaItem.swap]);
  static ArenaDeck preset(int index) => switch(index) {
    1 => ArenaDeck([ArenaItem.overcharge,ArenaItem.fusion,ArenaItem.reactor],[ArenaItem.swap,ArenaItem.relocate]),
    2 => ArenaDeck([ArenaItem.amplify,ArenaItem.degrade,ArenaItem.reactor],[ArenaItem.reduce,ArenaItem.hammer]),
    _ => standard(),
  };
  List<ArenaItem> get items => [...abilities,...powers];
  String encode()=>items.map((x)=>x.name).join(',');
  static ArenaDeck decode(String? value,int fallback) {
    try {
      final entries=value!.split(',').map((x)=>ArenaItem.values.byName(x=='transmutation'?'amplify':x)).toList();
      if(entries.length!=5) return preset(fallback);
      return ArenaDeck(entries.sublist(0,3),entries.sublist(3));
    } catch (_) { return preset(fallback); }
  }
}
