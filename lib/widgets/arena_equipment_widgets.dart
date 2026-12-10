import 'package:flutter/material.dart';
import '../services/arena_equipment.dart';

const arenaGold=Color(0xffd5b16a);
const arenaPurple=Color(0xff302044);
const arenaFrameDir='assets/arena_ui/frames';
const arenaEnergyAsset='assets/arena_ui/equipment/icon_energy.png';

class ArenaFrame extends StatelessWidget{
  const ArenaFrame({super.key,required this.name});
  final String name;
  @override Widget build(BuildContext context)=>Image.asset('$arenaFrameDir/$name.png',fit:BoxFit.fill,
    errorBuilder:(_,__,___)=>DecoratedBox(decoration:BoxDecoration(color:arenaPurple,border:Border.all(color:arenaGold),borderRadius:BorderRadius.circular(12))));
}

class ArenaEnergy extends StatelessWidget{
  const ArenaEnergy({super.key,required this.value,required this.accent});
  final int value;final Color accent;
  @override Widget build(BuildContext context)=>SizedBox(height:22,width:70,child:Stack(fit:StackFit.expand,children:[
    const ArenaFrame(name:'status_capsule'),
    Row(mainAxisAlignment:MainAxisAlignment.center,children:[
      Image.asset(arenaEnergyAsset,width:16,height:16),
      Flexible(child:FittedBox(child:Text('$value',style:TextStyle(color:accent,fontWeight:FontWeight.bold,fontSize:14)))),
    ])
  ]));
}

class ArenaItemView extends StatelessWidget{
  const ArenaItemView({super.key,required this.item,required this.polish,this.mini=false,this.enabled=true,this.used=false,this.selected=false,this.collection=false,this.onTap});
  final ArenaItem item;final bool polish,mini,enabled,used,selected,collection;final VoidCallback? onTap;
  @override Widget build(BuildContext context){
    final frame=collection?'collection_card':mini?'ability_mini_slot':item.isPower?'power_slot':'ability_card';
    return Tooltip(message:'${item.label(polish)} — ${item.description(polish)}',child:GestureDetector(onTap:onTap,child:AnimatedContainer(
      duration:const Duration(milliseconds:180),constraints:mini?const BoxConstraints(maxWidth:30,maxHeight:30):null,
      decoration:BoxDecoration(borderRadius:BorderRadius.circular(9),border:selected?Border.all(color:Colors.cyanAccent,width:2):null,
        boxShadow:selected?const [BoxShadow(color:Colors.cyanAccent,blurRadius:7)]:null),
      child:Opacity(opacity: used ? 0.32 : enabled ? 1.0 : 0.53,child:Stack(fit:StackFit.passthrough,alignment:Alignment.center,children:[
        Positioned.fill(child:ArenaFrame(name:frame)),
        Padding(padding:EdgeInsets.all(mini?3:5),child:Column(mainAxisSize:MainAxisSize.min,children:[
          Flexible(child:Image.asset(item.asset,fit:BoxFit.contain,width:mini?23:56,height:mini?23:43)),
          if(!mini) FittedBox(fit:BoxFit.scaleDown,child:Text(item.isPower?(used?'0/1':'1/1'):'◆ ${item.cost}',
            style:TextStyle(color:item.isPower?arenaGold:Colors.cyanAccent,fontWeight:FontWeight.bold,fontSize:11))),
          if(collection) Text(item.label(polish),textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:11))
        ])),
      ]))
    )));
  }
}

Future<void> showArenaItem(BuildContext context,ArenaItem item,bool polish)=>showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
  title:Text(item.label(polish)),content:Column(mainAxisSize:MainAxisSize.min,children:[
    Image.asset(item.asset,width:100,height:100),
    Text(item.description(polish)),
    const SizedBox(height:8),
    Text(item.isPower?(polish?'1 użycie na mecz':'1 use per match'):'${item.cost} ${polish?'energii':'energy'}'),
    Text(polish?'Dostępna w Classic V1':'Available in Classic V1'),
  ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(polish?'Zamknij':'Close'))]));
