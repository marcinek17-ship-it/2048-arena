import 'package:firstgame/screens/arena_match_screen.dart';
import 'package:firstgame/widgets/game_board_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Finder _imageAsset(String fileName) => find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName == 'assets/ui/$fileName',
    );

Finder _hudValue(String label) => find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    );

void main() {
  for (final size in [const Size(320, 650), const Size(412, 880)]) {
    testWidgets('Arena HUD and board frame align at ${size.width}px',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 32);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetPadding);

      await tester.pumpWidget(const MaterialApp(home: ArenaMatchScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Zaczynam ja'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpAndSettle();

      final hud = tester.getRect(_imageAsset('arena_match_hud_v2.png'));
      expect(hud.width / hud.height, closeTo(2100 / 749, 0.01));

      void expectInsideSlot(String label, Rect artSlot) {
        final content = tester.getRect(_hudValue(label));
        final scale = hud.width / 2100;
        final slot = Rect.fromLTWH(
          hud.left + artSlot.left * scale,
          hud.top + artSlot.top * scale,
          artSlot.width * scale,
          artSlot.height * scale,
        );
        expect(content.center.dx, closeTo(slot.center.dx, 1));
        expect(content.center.dy, closeTo(slot.center.dy, 1));
        expect(content.width, lessThanOrEqualTo(slot.width + 0.1));
        expect(content.height, lessThanOrEqualTo(slot.height + 0.1));
      }

      expectInsideSlot(
          'Twój wynik: 0', const Rect.fromLTRB(457, 305, 710, 425));
      expectInsideSlot(
          'Wynik bota: 0', const Rect.fromLTRB(1390, 305, 1643, 425));
      expectInsideSlot('Runda 1 z 10', const Rect.fromLTRB(495, 502, 820, 586));
      expectInsideSlot(
        'Pozostały czas: 30 s',
        const Rect.fromLTRB(865, 502, 1235, 586),
      );
      expectInsideSlot(
        'Pozostałe ruchy: 3',
        const Rect.fromLTRB(1280, 502, 1605, 586),
      );

      expect(find.text('ZAKOŃCZ TURĘ'), findsNothing);
      expect(find.text('WSPÓLNA PLANSZA 7 × 7'), findsNothing);

      final frame = tester.getRect(find.byKey(const Key('arena-board-frame')));
      final board = tester.getRect(find.byType(GameBoardWidget));
      expect(frame.width, closeTo(size.width - 10, 0.1));
      expect(frame.height, greaterThan(frame.width));
      expect(board.width, closeTo(board.height, 0.1));
      expect((board.center - frame.center).distance, lessThan(0.1));
      expect(board.width / size.width, greaterThan(0.89));
      expect(frame.top - hud.bottom, inInclusiveRange(35, 60));
      expect(frame.bottom, lessThanOrEqualTo(size.height - 32));
      expect((board.left - frame.left) / frame.width, closeTo(0.035, 0.005));
      expect(find.text('A'), findsNothing);
      expect(tester.takeException(), isNull);
      expect(_hudValue('Pozostałe ruchy: 3'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
