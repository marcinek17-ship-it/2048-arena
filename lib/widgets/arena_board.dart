import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import '../services/arena_match.dart';

enum ArenaPlaybackKind { swipe, refill, equipment }

/// One immutable presentation of an already committed engine action.
class ArenaBoardPlayback {
  ArenaBoardPlayback({
    required this.kind,required List<List<int>> before,required List<List<int>> after,
    required this.durationMs,this.slideMs=160,this.contactMs=480,
    List<ArenaTileMotion> motions=const [],List<int> spawned=const [],
  }):before=List.unmodifiable(before.expand((r)=>r)),after=List.unmodifiable(after.expand((r)=>r)),
     motions=List.unmodifiable(motions),spawned=List.unmodifiable(spawned);

  final ArenaPlaybackKind kind;
  final List<int> before,after,spawned;
  final List<ArenaTileMotion> motions;
  final int durationMs,slideMs,contactMs;

  static double _unit(double t)=>t.clamp(0.0,1.0).toDouble();
  static double _grow(double t)=>Curves.easeOutCubic.transform(_unit(t));
  static double _pop(double t)=>1+.12*math.sin(math.pi*_unit(t));
  ArenaVisualTile _at(int c,int v,{double scale=1,double glow=0})=>
    ArenaVisualTile('cell-$c',(c%7).toDouble(),(c~/7).toDouble(),v,scale,glow);

  List<ArenaVisualTile> sample(double elapsedMs){
    final t=elapsedMs.clamp(0.0,durationMs.toDouble()).toDouble();
    if(t>=durationMs)return [for(var c=0;c<49;c++)if(after[c]>0)_at(c,after[c])];
    if(kind==ArenaPlaybackKind.refill){
      final order={for(var i=0;i<spawned.length;i++)spawned[i]:i};
      final step=spawned.length<=1?0.0:(durationMs-180)/(spawned.length-1);
      final tiles=<ArenaVisualTile>[];
      for(var c=0;c<49;c++){
        if(after[c]<=0)continue;
        final index=order[c];
        if(index==null){tiles.add(_at(c,after[c]));continue;}
        final age=t-index*step;
        if(age>0)tiles.add(_at(c,after[c],scale:_grow(age/180),glow:1-_unit(age/180)));
      }
      return tiles;
    }
    final isSwipe=kind==ArenaPlaybackKind.swipe;
    final start=isSwipe?0:contactMs-slideMs;
    final contact=isSwipe?slideMs:contactMs;
    if(t<start)return [for(var c=0;c<49;c++)if(before[c]>0)_at(c,before[c])];
    if(t<contact){
      if(motions.isEmpty)return [for(var c=0;c<49;c++)if(before[c]>0)_at(c,before[c])];
      final p=Curves.easeOutCubic.transform(_unit((t-start)/slideMs));
      final sources=motions.map((m)=>m.from).toSet();
      return [
        for(var c=0;c<49;c++)if(before[c]>0&&!sources.contains(c))_at(c,before[c]),
        for(final m in motions)
          ArenaVisualTile('cell-${m.from}',m.from%7+(m.to%7-m.from%7)*p,
            m.from~/7+(m.to~/7-m.from~/7)*p,m.value,1,0),
      ];
    }
    final counts=<int,int>{};
    for(final m in motions){counts[m.to]=(counts[m.to]??0)+1;}
    final newborn=spawned.toSet();
    final settle=_unit((t-contact)/130);
    return [
      for(var c=0;c<49;c++)if(after[c]>0)
        if(newborn.contains(c))
          _at(c,after[c],scale:_grow((t-contact-(isSwipe?16:0))/150),glow:1-_unit((t-contact)/170))
        else if((counts[c]??0)>1||(!isSwipe&&before[c]!=after[c]))
          _at(c,after[c],scale:_pop(settle),glow:1-settle)
        else _at(c,after[c]),
    ];
  }
}

class ArenaVisualTile {
  const ArenaVisualTile(this.id,this.x,this.y,this.value,this.scale,this.glow);
  final String id;
  final double x,y,scale,glow;
  final int value;
}

/// Identical tile widget for static, moving, merged and newly spawned tiles.
class ArenaCrystalTile extends StatelessWidget {
  const ArenaCrystalTile({super.key,required this.value,this.glow=0});
  final int value;
  final double glow;

  static Color colorFor(int value)=>switch(value){
    2=>const Color(0xff7d6ba9),4=>const Color(0xff9567c4),8=>const Color(0xff508acb),
    16=>const Color(0xff32b3cd),32=>const Color(0xff309d79),64=>const Color(0xff5273ce),
    128=>const Color(0xffab57cc),256=>const Color(0xffdb5793),512=>const Color(0xffd65c53),
    1024=>const Color(0xffe89a40),2048=>const Color(0xffe9c452),4096=>const Color(0xffede4bc),
    _=>const Color(0xffd7f0e2)
  };

  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,c){
    final color=colorFor(value),size=math.min(c.maxWidth,c.maxHeight);
    final darkText=value>=1024;
    final edge=Color.lerp(color,darkText?const Color(0xfffff1b3):Colors.white,.53)!;
    final bright=Color.lerp(color,Colors.white,.29)!;
    final deep=Color.lerp(color,const Color(0xff24213d),.18)!;
    final ink=darkText?const Color(0xff352443):const Color(0xfffffafd);
    return DecoratedBox(decoration:BoxDecoration(
      borderRadius:BorderRadius.circular(size*.13),
      gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[bright,color,deep],stops:const [0,.48,1]),
      border:Border.all(color:Color.lerp(edge,Colors.white,glow*.45)!,width:math.max(.65,size*.024)),
      boxShadow:[BoxShadow(color:const Color(0xff120f24).withValues(alpha:.42),blurRadius:2,offset:const Offset(0,1)),
        if(glow>0)BoxShadow(color:edge.withValues(alpha:.6*glow),blurRadius:size*.16)],
    ),child:Stack(fit:StackFit.expand,children:[
      Padding(padding:EdgeInsets.all(size*.085),child:DecoratedBox(decoration:BoxDecoration(
        borderRadius:BorderRadius.circular(size*.085),border:Border.all(color:Colors.white.withValues(alpha:.23),width:.65)))),
      Center(child:Padding(padding:EdgeInsets.symmetric(horizontal:size*.10),child:FittedBox(fit:BoxFit.scaleDown,
        child:Text('$value',style:TextStyle(height:1,fontSize:size*.53,fontWeight:FontWeight.w900,letterSpacing:-.45,color:ink,
          shadows:darkText?const [Shadow(color:Color(0x66ffffff),offset:Offset(0,.7))]:
            const [Shadow(color:Color(0xcc21172e),offset:Offset(0,1),blurRadius:2)]))))),
    ]));
  });
}

/// One permanent grid, plus individually positioned widgets above it. No alternate painter
/// or different tile geometry during animation.
class ArenaBoard extends StatefulWidget {
  const ArenaBoard({super.key,required this.board,required this.onSwipe,required this.onTileTap,
    this.playback,this.revision=0,this.inputEnabled=true,this.selectionMode=false,
    this.selected=const {},this.valid});
  final List<List<int>> board;
  final ArenaBoardPlayback? playback;
  final int revision;
  final bool inputEnabled,selectionMode;
  final Set<int> selected;
  final Set<int>? valid;
  final void Function(String) onSwipe;
  final void Function(int,int) onTileTap;
  @override State<ArenaBoard> createState()=>_ArenaBoardState();
}

class _ArenaBoardState extends State<ArenaBoard>{
  Offset drag=Offset.zero;
  bool tracking=false;
  static const double frameInset=9;

  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,c){
    final size=math.min(c.maxWidth,c.maxHeight);
    final inner=math.max(0.0,size-frameInset*2);
    final gap=inner*.0065;
    final tile=math.max(0.0,(inner-gap*8)/7);
    final step=tile+gap;
    double left(double x)=>frameInset+gap+x*step;
    double top(double y)=>frameInset+gap+y*step;
    final playback=widget.playback;
    return SizedBox(width:size,height:size,child:GestureDetector(
      behavior:HitTestBehavior.opaque,
      dragStartBehavior:DragStartBehavior.down,
      onPanStart:(_){tracking=widget.inputEnabled&&!widget.selectionMode;drag=Offset.zero;},
      onPanUpdate:(d){if(tracking)drag+=d.delta;},
      onPanCancel:(){tracking=false;drag=Offset.zero;},
      onPanEnd:(_){
        if(!tracking||!widget.inputEnabled||widget.selectionMode){tracking=false;return;}
        tracking=false;
        if(math.max(drag.dx.abs(),drag.dy.abs())<math.max(13.0,size*.04))return;
        widget.onSwipe(drag.dx.abs()>drag.dy.abs()?(drag.dx<0?'left':'right'):(drag.dy<0?'up':'down'));
      },
      onTapUp:(d){
        if(!widget.inputEnabled||!widget.selectionMode||step<=0)return;
        final x=d.localPosition.dx-frameInset-gap,y=d.localPosition.dy-frameInset-gap;
        if(x<0||y<0)return;
        final col=(x/step).floor(),row=(y/step).floor();
        if(col>=7||row>=7||x-col*step>tile||y-row*step>tile)return;
        widget.onTileTap(row,col);
      },
      child:Stack(fit:StackFit.expand,children:[
        const CustomPaint(painter:_CrystalFramePainter()),
        Positioned.fill(left:frameInset,top:frameInset,right:frameInset,bottom:frameInset,
          child:DecoratedBox(decoration:BoxDecoration(color:const Color(0xff262235),
            borderRadius:BorderRadius.circular(7),border:Border.all(color:const Color(0xff6a5a72),width:.7)))),
        for(var i=0;i<49;i++)Positioned(left:left((i%7).toDouble()),top:top((i~/7).toDouble()),width:tile,height:tile,
          child:DecoratedBox(decoration:BoxDecoration(color:const Color(0xff393247),
            borderRadius:BorderRadius.circular(tile*.13),border:Border.all(color:const Color(0xff544b63),width:.65)))),
        TweenAnimationBuilder<double>(
          key:ValueKey(widget.revision),tween:Tween(begin:0.0,end:1.0),
          duration:Duration(milliseconds:playback?.durationMs??0),
          builder:(context,t,_){
            final tiles=playback!=null?playback.sample(t*playback.durationMs):[
              for(var r=0;r<7;r++)for(var col=0;col<7;col++)if(widget.board[r][col]>0)
                ArenaVisualTile('cell-${r*7+col}',col.toDouble(),r.toDouble(),widget.board[r][col],1,0)
            ];
            return Stack(fit:StackFit.expand,clipBehavior:Clip.none,children:[
              for(final visual in tiles)Positioned(key:ValueKey(visual.id),left:left(visual.x),top:top(visual.y),width:tile,height:tile,
                child:Transform.scale(scale:visual.scale,child:ArenaCrystalTile(value:visual.value,glow:visual.glow))),
            ]);
          }),
        if(widget.selectionMode)
          for(var i=0;i<49;i++)if(widget.selected.contains(i)||widget.valid?.contains(i)==true)
            Positioned(left:left((i%7).toDouble()),top:top((i~/7).toDouble()),width:tile,height:tile,
              child:IgnorePointer(child:DecoratedBox(decoration:BoxDecoration(borderRadius:BorderRadius.circular(tile*.13),
                border:Border.all(color:widget.selected.contains(i)?Colors.amberAccent:Colors.cyanAccent,width:widget.selected.contains(i)?2.8:1.6))))),
      ])));
  });
}

class _CrystalFramePainter extends CustomPainter{
  const _CrystalFramePainter();
  @override void paint(Canvas canvas,Size size){
    if(size.shortestSide<24)return;
    final rect=Offset.zero&size;
    final outline=RRect.fromRectAndRadius(rect.deflate(1.0),const Radius.circular(12));
    canvas.drawRRect(outline,Paint()..shader=const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,
      colors:[Color(0xff8e7050),Color(0xff483958),Color(0xff5d4961),Color(0xffc7a36c)]).createShader(rect));
    canvas.drawRRect(outline,Paint()..style=PaintingStyle.stroke..strokeWidth=1.6..color=const Color(0xffe6c58e));
    canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(5),const Radius.circular(9)),
      Paint()..style=PaintingStyle.stroke..strokeWidth=.85..color=const Color(0xffe0b778));
    for(final corner in [Offset(5,5),Offset(size.width-5,5),Offset(5,size.height-5),Offset(size.width-5,size.height-5)]){
      final sx=corner.dx<size.width/2?1.0:-1.0,sy=corner.dy<size.height/2?1.0:-1.0;
      final path=Path()..moveTo(corner.dx,corner.dy+sy*13)..lineTo(corner.dx,corner.dy+sy*3)
        ..lineTo(corner.dx+sx*3,corner.dy)..lineTo(corner.dx+sx*13,corner.dy);
      canvas.drawPath(path,Paint()..style=PaintingStyle.stroke..strokeWidth=2..strokeCap=StrokeCap.round..color=const Color(0xffffdf9b));
      canvas.drawCircle(corner+Offset(sx*3,sy*3),2,Paint()..color=const Color(0xffa5ddf0));
    }
  }
  @override bool shouldRepaint(covariant _CrystalFramePainter oldDelegate)=>false;
}
