import 'package:firstgame/screens/arena_match_screen.dart';
import 'package:firstgame/widgets/arena_board.dart';
import 'package:firstgame/widgets/arena_equipment_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main(){
  for(final size in [const Size(320,650),const Size(412,880)]){
    testWidgets('Variant C layout at ${size.width}px',(tester)async{
      tester.view.devicePixelRatio=1;
      tester.view.physicalSize=size;
      tester.view.padding=const FakeViewPadding(top:24,bottom:32);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetPadding);
      await tester.pumpWidget(const MaterialApp(home:ArenaMatchScreen(humanStarts:true)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds:500));
      expect(find.byType(ArenaCrystalTile),findsWidgets);
      expect(tester.widget<ArenaBoard>(find.byType(ArenaBoard)).inputEnabled,isFalse);
      await tester.pump(const Duration(milliseconds:2100));
      expect(find.text('YOUR TURN'),findsWidgets);
      expect(tester.widget<ArenaBoard>(find.byType(ArenaBoard)).inputEnabled,isTrue);
      await tester.pump(const Duration(milliseconds:250));
      expect(find.byType(ArenaEnergy),findsNWidgets(2));
      expect(find.byWidgetPredicate((w)=>w is Image && w.image is AssetImage && (w.image as AssetImage).assetName=='assets/ui/arena_match_hud_v2.png'),findsOneWidget);
      expect(find.byType(ArenaItemView),findsNWidgets(13));
      final powers=find.byWidgetPredicate((w)=>w is ArenaItemView && w.item.isPower);
      expect(powers,findsNWidgets(4));
      for(final element in powers.evaluate()){
        final rect=tester.getRect(find.byWidget(element.widget));
        expect(rect.bottom,lessThanOrEqualTo(size.height-32));
      }
      final board=tester.getRect(find.byType(ArenaBoard));
      expect(board.width,closeTo(board.height,1));
      expect(board.width,greaterThan(size.width*.72));
      expect(board.bottom,lessThan(size.height-32));
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
