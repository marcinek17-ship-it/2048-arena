import 'package:firstgame/screens/arena_collection_screen.dart';
import 'package:firstgame/widgets/arena_equipment_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main(){
  for(final size in [const Size(320,650),const Size(412,880)]){
    testWidgets('Collection and deck editor stay within layout at ${size.width}px',(tester)async{
      tester.view.devicePixelRatio=1;
      tester.view.physicalSize=size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final model=ArenaLoadout();
      addTearDown(model.dispose);
      await tester.pumpWidget(MaterialApp(home:ArenaCollectionScreen(loadout:model)));
      await tester.pump();
      expect(find.byType(ArenaItemView),findsNWidgets(7));
      expect(tester.takeException(),isNull);
      await tester.tap(find.text('Powers'));
      await tester.pump();
      expect(find.byType(ArenaItemView),findsNWidgets(4));
      expect(tester.takeException(),isNull);
      await tester.tap(find.text('Decks'));
      await tester.pump();
      expect(find.text('DECK 1'),findsOneWidget);
      await tester.tap(find.text('Edit').first);
      await tester.pumpAndSettle();
      expect(find.text('SAVE DECK'),findsOneWidget);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
