import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/arena_equipment.dart';
import '../widgets/arena_equipment_widgets.dart';

class ArenaLoadout extends ChangeNotifier {
  final List<ArenaDeck> decks=List.generate(3,ArenaDeck.preset);
  int active=0;
  bool _disposed=false;
  @override void dispose(){_disposed=true;super.dispose();}
  ArenaDeck get deck=>decks[active];
  Future<void> load() async {
    final prefs=await SharedPreferences.getInstance();
    if(_disposed)return;
    active=(prefs.getInt('arena_active_deck_v1')??0).clamp(0,2).toInt();
    for(var i=0;i<3;i++){decks[i]=ArenaDeck.decode(prefs.getString('arena_deck_v1_$i'),i);}
    notifyListeners();
  }
  Future<void> select(int index) async{
    if(index<0||index>=3)return;
    active=index;notifyListeners();
    final prefs=await SharedPreferences.getInstance();
    await prefs.setInt('arena_active_deck_v1',index);
  }
  Future<void> save(int index,ArenaDeck deck) async{
    decks[index]=deck;notifyListeners();
    final prefs=await SharedPreferences.getInstance();
    await prefs.setString('arena_deck_v1_$index',deck.encode());
  }
}

class ArenaDeckPreview extends StatelessWidget{
  const ArenaDeckPreview({super.key,required this.deck,required this.polish});
  final ArenaDeck deck; final bool polish;
  @override Widget build(BuildContext context)=>Row(children:[
    for(final item in deck.items) Expanded(child:Padding(padding:const EdgeInsets.all(2),
      child:SizedBox(height:65,child:ArenaItemView(item:item,polish:polish,onTap:()=>showArenaItem(context,item,polish)))))
  ]);
}

class ArenaCollectionScreen extends StatefulWidget {
  const ArenaCollectionScreen({super.key,required this.loadout,this.embedded=false});
  final ArenaLoadout loadout;final bool embedded;
  @override State<ArenaCollectionScreen> createState()=>_ArenaCollectionScreenState();
}

class _ArenaCollectionScreenState extends State<ArenaCollectionScreen>{
  int tab=2;
  bool get polish=>Localizations.localeOf(context).languageCode=='pl';
  String tr(String pl,String en)=>polish?pl:en;
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:widget.loadout,builder:(context,_){
    final body=SafeArea(child:Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(12,10,12,4),child:Text(tr('Kolekcja','Collection'),style:const TextStyle(color:arenaGold,fontSize:23,fontWeight:FontWeight.bold))),
      Padding(padding:const EdgeInsets.all(8),child:Row(children:[
        for(final entry in [tr('Moce','Abilities'),tr('Powery','Powers'),tr('Zestawy','Decks')].asMap().entries)
          Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:2),child:ChoiceChip(label:Text(entry.value),selected:tab==entry.key,onSelected:(_)=>setState(()=>tab=entry.key))))
      ])),
      Expanded(child:tab==2?ListView(padding:EdgeInsets.fromLTRB(12,12,12,widget.embedded?110:12),children:[
        for(var i=0;i<3;i++) Card(color:arenaPurple,child:Padding(padding:const EdgeInsets.all(10),child:Column(children:[
          Row(children:[Expanded(child:Text('${tr('Zestaw','Deck')} ${i+1}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold))),
            if(widget.loadout.active==i) const Icon(Icons.check_circle,color:Colors.cyanAccent),
            TextButton(onPressed:()=>edit(i),child:Text(tr('Edytuj','Edit'))),
          ]),
          ArenaDeckPreview(deck:widget.loadout.decks[i],polish:polish),
          FilledButton(onPressed:widget.loadout.active==i?null:()=>widget.loadout.select(i),child:Text(widget.loadout.active==i?tr('Aktywny','Active'):tr('Wybierz','Select')))
        ])))
      ]):GridView.count(crossAxisCount:3,childAspectRatio:.74,padding:EdgeInsets.fromLTRB(12,12,12,widget.embedded?110:12),crossAxisSpacing:8,mainAxisSpacing:8,children:[
        for(final item in ArenaItem.values.where((i)=>i.isPower==(tab==1))) ArenaItemView(item:item,polish:polish,collection:true,onTap:()=>showArenaItem(context,item,polish))
      ]))
    ]));
    return widget.embedded?ColoredBox(color:const Color(0xff171228),child:body):Scaffold(backgroundColor:const Color(0xff171228),appBar:AppBar(title:Text(tr('Classic','Classic'))),body:body);
  });
  Future<void> edit(int index)async{
    final deck=await Navigator.push<ArenaDeck>(context,MaterialPageRoute(builder:(_)=>_DeckEditor(deck:widget.loadout.decks[index])));
    if(deck!=null)await widget.loadout.save(index,deck);
  }
}
class _DeckEditor extends StatefulWidget{
  const _DeckEditor({required this.deck});final ArenaDeck deck;
  @override State<_DeckEditor> createState()=>_DeckEditorState();
}
class _DeckEditorState extends State<_DeckEditor>{
  late final List<ArenaItem> abilities=List.of(widget.deck.abilities);
  late final List<ArenaItem> powers=List.of(widget.deck.powers);
  bool get polish=>Localizations.localeOf(context).languageCode=='pl';
  String tr(String pl,String en)=>polish?pl:en;
  void toggle(ArenaItem item){
    final list=item.isPower?powers:abilities;final limit=item.isPower?2:3;
    setState((){if(list.contains(item)){list.remove(item);}else if(list.length<limit){list.add(item);}else{ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tr('Usuń najpierw jeden element','Remove an item first'))));}});
  }
  Widget section(bool power)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(power?'${tr('Powery','Powers')} ${powers.length}/2':'${tr('Moce','Abilities')} ${abilities.length}/3',style:const TextStyle(color:arenaGold,fontSize:18,fontWeight:FontWeight.bold)),
    const SizedBox(height:8),
    GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:3,childAspectRatio:.86,mainAxisSpacing:8,crossAxisSpacing:8,children:[
      for(final item in ArenaItem.values.where((x)=>x.isPower==power)) ArenaItemView(item:item,polish:polish,collection:true,selected:(power?powers:abilities).contains(item),onTap:()=>toggle(item))
    ])
  ]);
  @override Widget build(BuildContext context)=>Scaffold(backgroundColor:const Color(0xff171228),appBar:AppBar(title:Text(tr('Edytuj zestaw','Edit deck'))),
    body:ListView(padding:const EdgeInsets.all(12),children:[section(false),const SizedBox(height:16),section(true),const SizedBox(height:12)]),
    bottomNavigationBar:SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:FilledButton(onPressed:abilities.length==3&&powers.length==2?()=>Navigator.pop(context,ArenaDeck(abilities,powers)):null,child:Text(tr('Zapisz zestaw','Save deck'))))));
}
