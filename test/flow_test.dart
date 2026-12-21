import 'package:asistente_regalo/app.dart';
import 'package:asistente_regalo/core/services/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _boot(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const GiftApp(splash: false));
}

/// Pasa los diálogos tocando la zona de texto hasta que aparezca [target].
Future<void> _tapUntil(WidgetTester tester, Finder target) async {
  for (var i = 0; i < 80 && target.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tapAt(const Offset(1100, 230));
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(target, findsOneWidget);
}

Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() => AudioService.instance.enabled = false);

  for (final who in ['👩 A mi mamá', '😎 A Osmany']) {
    testWidgets(
      '$who: aparece el botón de reintento y se vuelve a las opciones',
      (tester) async {
        await _boot(tester);
        await _tapUntil(tester, find.text('👩 A mi mamá'));
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.text(who));
        final retry = find.text('VOLVER A INTENTARLO');
        await _tapUntil(tester, retry);
        await tester.pump(const Duration(seconds: 1));
        // El botón tiene tamaño real y se puede pulsar.
        expect(tester.getSize(retry).width, greaterThan(50));
        await tester.tap(retry);
        await tester.pump(const Duration(seconds: 2));
        expect(find.text('🎀 A mí'), findsOneWidget);
        expect(find.text('👩 A mi mamá'), findsOneWidget);
        await _end(tester);
      },
    );
  }
}
