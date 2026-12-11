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

/// Test icons for the split abilities; no number badges on the arrows.
class ArenaAbilityArt extends StatelessWidget{
  const ArenaAbilityArt({super.key,required this.item});
  final ArenaItem item;
  @override Widget build(BuildContext context){
    if(item!=ArenaItem.amplify&&item!=ArenaItem.degrade)return Image.asset(item.asset,fit:BoxFit.contain);
    return CustomPaint(painter:_SplitArrowPainter(item==ArenaItem.amplify));
  }
}
class _SplitArrowPainter extends CustomPainter{
  const _SplitArrowPainter(this.up);
  final bool up;
  @override void paint(Canvas canvas,Size size){
    if(size.shortestSide<=0)return;
    final s=size.shortestSide;
    canvas.save();
    canvas.translate((size.width-s)/2,(size.height-s)/2);
    canvas.scale(s/100,s/100);
    if(!up){canvas.translate(100,100);canvas.rotate(3.141592653589793);}
    final light=up?const Color(0xffc7ffb0):const Color(0xffffb3ac);
    final mid=up?const Color(0xff45e66e):const Color(0xfffa5353);
    final dark=up?const Color(0xff177b46):const Color(0xff9b213d);
    canvas.drawCircle(const Offset(50,50),43,Paint()..color=mid.withValues(alpha:.13));
    for(final x in [24.0,50.0,76.0]){
      final y=x==50?10.0:23.0;
      final arrow=Path()..moveTo(x,y)..lineTo(x+12,y+23)..lineTo(x+5,y+23)..lineTo(x+5,84)
        ..lineTo(x-5,84)..lineTo(x-5,y+23)..lineTo(x-12,y+23)..close();
      canvas.drawPath(arrow,Paint()..shader=LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,
        colors:[light,mid,dark]).createShader(const Rect.fromLTWH(0,0,100,100)));
      canvas.drawPath(arrow,Paint()..style=PaintingStyle.stroke..strokeWidth=1.3..color=light);
    }
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _SplitArrowPainter old)=>old.up!=up;
}

class ArenaItemView extends StatelessWidget{
  const ArenaItemView({super.key,required this.item,required this.polish,this.mini=false,this.enabled=true,this.used=false,this.selected=false,this.collection=false,this.onTap});
  final ArenaItem item;final bool polish,mini,enabled,used,selected,collection;final VoidCallback? onTap;
  @override Widget build(BuildContext context){
    final frame=collection?'collection_card':mini?'ability_mini_slot':item.isPower?'power_slot':'ability_card';
    return Tooltip(message:'${item.label(polish)} — ${item.description(polish)}',child:GestureDetector(
      behavior:HitTestBehavior.opaque,onTap:onTap,child:LayoutBuilder(builder:(context,c){
        final h=c.maxHeight.isFinite?c.maxHeight:(mini?29.0:collection?142.0:item.isPower?54.0:76.0);
        final w=c.maxWidth.isFinite?c.maxWidth:h*.82;
        final maxW=mini?h:item.isPower&&!collection?h*.94:h*.76;
        final cardW=w<maxW?w:maxW;
        final cardH=cardW<maxW?h*cardW/maxW:h;
        return Center(child:SizedBox(width:cardW,height:cardH,child:Stack(fit:StackFit.expand,children:[
          Opacity(opacity: used ? 0.38 : enabled ? 1.0 : 0.64,child:Stack(fit:StackFit.expand,children:[
            ArenaFrame(name:frame),
            Positioned(left:cardW*.15,right:cardW*.15,top:cardH*(mini ? 0.13:.10),bottom:cardH*(mini ? 0.13:collection ? 0.34:.27),
              child:ArenaAbilityArt(item:item)),
            if(!mini) Positioned(left:cardW*.12,right:cardW*.12,bottom:cardH*(collection ? 0.20:.10),height:cardH*.17,
              child:Center(child:FittedBox(fit:BoxFit.scaleDown,child:Container(
                padding:const EdgeInsets.symmetric(horizontal:5,vertical:1),
                decoration:BoxDecoration(color:const Color(0xee171228),borderRadius:BorderRadius.circular(9),border:Border.all(color:item.isPower?arenaGold:const Color(0xff56b6ce),width:.7)),
                child:Row(mainAxisSize:MainAxisSize.min,children:[
                  if(!item.isPower) Image.asset(arenaEnergyAsset,width:13,height:13),
                  Text(item.isPower?(used?'0/1':'1/1'):'${item.cost}',style:const TextStyle(color:Colors.white,fontSize:13,fontWeight:FontWeight.w900)),
                ]))))),
            if(collection) Positioned(left:cardW*.10,right:cardW*.10,bottom:cardH*.045,height:cardH*.15,
              child:Center(child:FittedBox(fit:BoxFit.scaleDown,child:Text(item.label(polish),maxLines:1,
                style:const TextStyle(color:Colors.white,fontSize:12,fontWeight:FontWeight.bold,shadows:[Shadow(color:Colors.black,blurRadius:3)]))))),
          ])),
          if(selected) Positioned.fill(child:IgnorePointer(child:DecoratedBox(decoration:BoxDecoration(
            borderRadius:BorderRadius.circular(10),border:Border.all(color:Colors.cyanAccent,width:2))))),
          if(selected&&collection) const Positioned(top:2,right:2,child:Icon(Icons.check_circle,color:Colors.cyanAccent,size:17)),
          if(used) const Center(child:Icon(Icons.check_circle_outline,color:Colors.white70,size:19)),
        ])));
      })));
  }
}

Future<void> showArenaItem(BuildContext context,ArenaItem item,bool polish)=>showDialog<void>(context:context,builder:(ctx)=>Dialog(
  backgroundColor:Colors.transparent,child:ArenaPanel(child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
    Text(item.label(polish),textAlign:TextAlign.center,style:const TextStyle(color:arenaGold,fontSize:21,fontWeight:FontWeight.w900)),
    const SizedBox(height:8),
    SizedBox(width:126,height:152,child:ArenaItemView(item:item,polish:polish)),
    const SizedBox(height:10),
    Text(item.description(polish),textAlign:TextAlign.center,style:const TextStyle(color:Colors.white,fontSize:15)),
    const SizedBox(height:8),
    Text(item.isPower?(polish?'1 użycie na mecz':'1 use per match'):'${item.cost} ${polish?'energii':'energy'}',
      style:const TextStyle(color:Colors.cyanAccent,fontWeight:FontWeight.w800)),
    const SizedBox(height:5),
    Text(polish?'Dostępna w trybie Classic':'Available in Classic mode',style:const TextStyle(color:Colors.white70,fontSize:12)),
    const SizedBox(height:15),
    ArenaButton(label:polish?'Zamknij':'Close',gold:true,onTap:()=>Navigator.pop(ctx)),
  ])))));

class ArenaPanel extends StatelessWidget {
  const ArenaPanel({super.key,required this.child,this.active=false,this.padding=const EdgeInsets.all(12)});
  final Widget child;final bool active;final EdgeInsets padding;
  @override Widget build(BuildContext context)=>Container(padding:padding,decoration:BoxDecoration(
    gradient:const LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0xe83e2c58),Color(0xf219142f)]),
    border:Border.all(color:active?const Color(0xff78ddeb):const Color(0xffae874b),width:active?1.8:1.2),
    borderRadius:BorderRadius.circular(16),boxShadow:const [BoxShadow(color:Colors.black45,blurRadius:8,offset:Offset(0,4))]),child:child);
}

class ArenaButton extends StatelessWidget {
  const ArenaButton({super.key,required this.label,required this.onTap,this.gold=false,this.icon,this.height=44});
  final String label;final VoidCallback? onTap;final bool gold;final IconData? icon;final double height;
  @override Widget build(BuildContext context)=>Opacity(opacity: onTap==null ? 0.55 : 1.0,child:Material(
    color:Colors.transparent,child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(12),child:Ink(
      height:height,decoration:BoxDecoration(borderRadius:BorderRadius.circular(12),
        gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:gold?[const Color(0xffffdf8c),const Color(0xffbc7c30)]:[const Color(0xff594578),const Color(0xff291c43)]),
        border:Border.all(color:gold?const Color(0xffffe8b3):arenaGold,width:1.2)),
      child:Padding(padding:const EdgeInsets.symmetric(horizontal:8),child:Center(child:FittedBox(fit:BoxFit.scaleDown,child:Row(mainAxisSize:MainAxisSize.min,children:[
        if(icon!=null)...[Icon(icon,color:gold?const Color(0xff39200d):arenaGold,size:19),const SizedBox(width:5)],
        Text(label,style:TextStyle(color:gold?const Color(0xff39200d):Colors.white,fontSize:gold?19:14,fontWeight:FontWeight.w900)),
      ]))))))));
}
