import 'package:asistente_regalo/core/services/audio_service.dart';
import 'package:asistente_regalo/core/widgets/animated_dialogue.dart';
import 'package:asistente_regalo/features/adventure/adventure_controller.dart';
import 'package:asistente_regalo/features/gift_selection/gift_selection_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() => AudioService.instance.enabled = false);
  testWidgets('al huir, el mensaje aparece junto al botón', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: GiftSelectionScreen(controller: AdventureController())),
    );
    for (var i = 0; i < 80 && find.text('🎀 A mí').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 300));
      final n = find.byType(Narrator);
      if (n.evaluate().isNotEmpty) {
        await tester.tap(n.first, warnIfMissed: false);
      }
    }
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('🎀 A mí'), findsOneWidget);
    await tester.tap(find.text('🎀 A mí'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Uy, casi. 😂'), findsOneWidget);
    final op = tester
        .widgetList<AnimatedOpacity>(
          find.ancestor(
            of: find.text('Uy, casi. 😂'),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .first;
    expect(op.opacity, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
}
