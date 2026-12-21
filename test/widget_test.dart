import 'dart:math';

import 'package:asistente_regalo/app.dart';
import 'package:asistente_regalo/core/services/audio_service.dart';
import 'package:asistente_regalo/features/gift_selection/runaway_button.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  hoverTests();
  setUpAll(() => AudioService.instance.enabled = false);

  testWidgets('la app arranca directamente en la primera dinámica', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GiftApp(splash: false));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('¡Hola, Agustina!'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('botón fugitivo: huye 5 veces y se selecciona a la sexta', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final logic = RunawayLogic(escapes: 5);
    final escapes = <int>[];
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 800,
              height: 420,
              child: RunawayArena(
                logic: logic,
                random: Random(3),
                onMe: () => selected++,
                onMom: () {},
                onOsmany: () {},
                onEscape: escapes.add,
              ),
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('🎀 A mí'));
      await tester.pump(const Duration(milliseconds: 800));
      expect(selected, 0);
    }
    expect(escapes, [0, 1, 2, 3, 4]);
    await tester.tap(find.text('🎀 A mí'));
    await tester.pump(const Duration(milliseconds: 800));
    expect(selected, 1);
    expect(escapes.length, 5);
    await tester.pumpWidget(const SizedBox());
  });
}

void hoverTests() {
  testWidgets(
    'botón fugitivo: con ratón escapa al acercar el cursor y el clic no cuenta',
    (tester) async {
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final logic = RunawayLogic(escapes: 5);
      var selected = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 800,
                height: 420,
                child: RunawayArena(
                  logic: logic,
                  random: Random(3),
                  onMe: () => selected++,
                  onMom: () {},
                  onOsmany: () {},
                  onEscape: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(5, 5));
      for (var i = 0; i < 5; i++) {
        await mouse.moveTo(tester.getCenter(find.text('🎀 A mí')));
        await tester.pump(const Duration(milliseconds: 800));
        expect(logic.attempts, i + 1);
        await mouse.moveTo(const Offset(5, 5));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(selected, 0);
      await mouse.moveTo(tester.getCenter(find.text('🎀 A mí')));
      await tester.pump(const Duration(milliseconds: 800));
      expect(logic.attempts, 5);
      await mouse.down(tester.getCenter(find.text('🎀 A mí')));
      await mouse.up();
      await tester.pump(const Duration(milliseconds: 800));
      expect(selected, 1);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
