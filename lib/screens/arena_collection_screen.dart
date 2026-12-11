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
    for(var i=0;i<3;i++){
      final key='arena_deck_v1_$i';
      final stored=prefs.getString(key);
      decks[i]=ArenaDeck.decode(stored,i);
      if(stored!=null&&stored.split(',').contains('transmutation')){
        await prefs.setString(key,decks[i].encode());
      }
      if(_disposed)return;
    }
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
  const ArenaDeckPreview({super.key,required this.deck,required this.polish,this.height=72});
  final ArenaDeck deck; final bool polish;final double height;
  @override Widget build(BuildContext context)=>Row(children:[
    for(final item in deck.abilities) Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:2),
      child:SizedBox(height:height,child:ArenaItemView(item:item,polish:polish,onTap:()=>showArenaItem(context,item,polish))))),
    Container(height:height*.7,width:1,margin:const EdgeInsets.symmetric(horizontal:4),color:arenaGold.withValues(alpha:.5)),
    for(final item in deck.powers) Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:2),
      child:SizedBox(height:height*.76,child:ArenaItemView(item:item,polish:polish,onTap:()=>showArenaItem(context,item,polish)))))
  ]);
}

class _CollectionBackdrop extends StatelessWidget{
  const _CollectionBackdrop({required this.child});
  final Widget child;
  @override Widget build(BuildContext context)=>Stack(fit:StackFit.expand,children:[
    Image.asset('assets/ui/arena_lobby_background_v1.png',fit:BoxFit.cover),
    const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,
      colors:[Color(0x80191132),Color(0xe41b1632),Color(0xf0121025)]))),
    child
  ]);
}

class ArenaCollectionScreen extends StatefulWidget {
  const ArenaCollectionScreen({super.key,required this.loadout,this.embedded=false});
  final ArenaLoadout loadout;final bool embedded;
  @override State<ArenaCollectionScreen> createState()=>_ArenaCollectionScreenState();
}

class _ArenaCollectionScreenState extends State<ArenaCollectionScreen>{
  int tab=0;
  bool get polish=>Localizations.localeOf(context).languageCode=='pl';
  String tr(String pl,String en)=>polish?pl:en;
  Widget tabs()=>Row(children:[
    for(final entry in [tr('Moce','Abilities'),tr('Powery','Powers'),tr('Zestawy','Decks')].asMap().entries)
      Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:2),child:ArenaButton(label:entry.value,
        gold:tab==entry.key,height:43,onTap:()=>setState(()=>tab=entry.key))))
  ]);

  Widget deckCard(int index){
    final active=widget.loadout.active==index;
    return Padding(padding:const EdgeInsets.only(bottom:12),child:ArenaPanel(active:active,child:Column(children:[
      Row(children:[
        Expanded(child:Text('${tr('ZESTAW','DECK')} ${index+1}',style:const TextStyle(color:arenaGold,fontSize:17,fontWeight:FontWeight.w900))),
        if(active) Text(tr('AKTYWNY','ACTIVE'),style:const TextStyle(color:Colors.cyanAccent,fontSize:11,fontWeight:FontWeight.bold)),
      ]),
      const SizedBox(height:7),
      ArenaDeckPreview(deck:widget.loadout.decks[index],polish:polish,height:83),
      const SizedBox(height:8),
      Row(children:[
        Expanded(child:ArenaButton(label:tr('Edytuj','Edit'),icon:Icons.edit_outlined,onTap:()=>edit(index))),
        const SizedBox(width:8),
        Expanded(child:ArenaButton(label:active?tr('Wybrany','Selected'):tr('Wybierz','Select'),gold:!active,
          icon:active?Icons.check:Icons.check_circle_outline,onTap:active?null:()=>widget.loadout.select(index))),
      ])
    ])));
  }

  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:widget.loadout,builder:(context,_){
    final bottom=widget.embedded?112.0:16.0;
    final items=ArenaItem.values.where((i)=>i.isPower==(tab==1)).toList();
    final body=_CollectionBackdrop(child:SafeArea(child:Column(children:[
      const SizedBox(height:14),
      Text(tr('KOLEKCJA','COLLECTION'),style:const TextStyle(color:arenaGold,fontSize:26,fontWeight:FontWeight.w900,letterSpacing:2,shadows:[Shadow(color:Colors.black,blurRadius:6)])),
      const SizedBox(height:12),
      Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:tabs()),
      const SizedBox(height:12),
      Expanded(child:tab==2?
        ListView(padding:EdgeInsets.fromLTRB(13,0,13,bottom),children:[for(var i=0;i<3;i++)deckCard(i)]):
        ListView(padding:EdgeInsets.fromLTRB(13,0,13,bottom),children:[
          ArenaPanel(padding:const EdgeInsets.symmetric(horizontal:12,vertical:9),child:Row(children:[
            Expanded(child:Text(tab==0?tr('Odblokowane moce','Unlocked abilities'):tr('Odblokowane powery','Unlocked powers'),
              style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold))),
            Text('${items.length}/${items.length}',style:const TextStyle(color:arenaGold,fontWeight:FontWeight.w900)),
          ])),
          const SizedBox(height:12),
          GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:3,
            childAspectRatio:.72,crossAxisSpacing:7,mainAxisSpacing:12,children:[
              for(final item in items) ArenaItemView(item:item,polish:polish,collection:true,onTap:()=>showArenaItem(context,item,polish))
            ]),
          const SizedBox(height:12),
          Text(tr('Wybierz kartę, aby poznać jej działanie.','Tap a card to learn how it works.'),
            textAlign:TextAlign.center,style:const TextStyle(color:Colors.white70,fontSize:12)),
        ]))
    ])));
    return widget.embedded?body:Scaffold(backgroundColor:const Color(0xff171228),appBar:AppBar(backgroundColor:const Color(0xff211733),foregroundColor:arenaGold),body:body);
  });
  Future<void> edit(int index)async{
    final deck=await Navigator.push<ArenaDeck>(context,MaterialPageRoute(builder:(_)=>_DeckEditor(deck:widget.loadout.decks[index])));
    if(deck!=null&&mounted)await widget.loadout.save(index,deck);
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
    if(list.contains(item)){setState(()=>list.remove(item));return;}
    if(list.length<limit){setState(()=>list.add(item));return;}
    showDialog<ArenaItem>(context:context,builder:(ctx)=>SimpleDialog(backgroundColor:const Color(0xff251a40),
      title:Text(tr('Którą kartę wymienić?','Replace which card?'),style:const TextStyle(color:arenaGold)),
      children:[for(final old in list) SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,old),
        child:Row(children:[SizedBox(width:36,height:36,child:ArenaAbilityArt(item:old)),const SizedBox(width:9),
          Expanded(child:Text(old.label(polish),style:const TextStyle(color:Colors.white)))]))])).then((old){
      if(old!=null&&mounted&&list.contains(old)&&!list.contains(item))setState(()=>list[list.indexOf(old)]=item);
    });
  }

  Widget section(bool power){
    final list=power?powers:abilities;
    return ArenaPanel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Expanded(child:Text(power?tr('POWERY','POWERS'):tr('MOCE','ABILITIES'),style:const TextStyle(color:arenaGold,fontSize:16,fontWeight:FontWeight.w900))),
        Text('${list.length}/${power?2:3}',style:TextStyle(color:list.length==(power?2:3)?Colors.cyanAccent:Colors.white70,fontWeight:FontWeight.bold))]),
      const SizedBox(height:8),
      SizedBox(height:76,child:Row(children:[
        for(var i=0;i<(power?2:3);i++)
          Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:i<list.length?
            ArenaItemView(item:list[i],polish:polish,onTap:()=>toggle(list[i])):
            Center(child:Container(width:48,height:62,decoration:BoxDecoration(color:const Color(0x88171128),
              border:Border.all(color:arenaGold.withValues(alpha:.5)),borderRadius:BorderRadius.circular(9)),child:const Icon(Icons.add,color:arenaGold)))))
      ])),
      const SizedBox(height:10),
      const Divider(color:Color(0x558a7250)),
      Text(tr('Dostępne karty','Available cards'),style:const TextStyle(color:Colors.white70,fontSize:12)),
      const SizedBox(height:8),
      GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:3,childAspectRatio:.73,mainAxisSpacing:9,crossAxisSpacing:6,children:[
        for(final item in ArenaItem.values.where((x)=>x.isPower==power))
          ArenaItemView(item:item,polish:polish,collection:true,selected:list.contains(item),onTap:()=>toggle(item))
      ])
    ]));
  }
  @override Widget build(BuildContext context)=>Scaffold(backgroundColor:const Color(0xff171228),
    appBar:AppBar(backgroundColor:const Color(0xff211733),foregroundColor:arenaGold,title:Text(tr('Edytuj zestaw','Edit deck'))),
    body:_CollectionBackdrop(child:ListView(padding:const EdgeInsets.all(12),children:[
      Text(tr('Dotknij karty, aby dodać, usunąć lub wymienić wyposażenie.','Tap a card to add, remove or replace equipment.'),
        style:const TextStyle(color:Colors.white70,fontSize:12),textAlign:TextAlign.center),
      const SizedBox(height:12),section(false),const SizedBox(height:14),section(true)
    ])),
    bottomNavigationBar:SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:ArenaButton(gold:true,height:52,
      onTap:abilities.length==3&&powers.length==2?()=>Navigator.pop(context,ArenaDeck(abilities,powers)):null,
      label:tr('ZAPISZ ZESTAW','SAVE DECK')))));
}
