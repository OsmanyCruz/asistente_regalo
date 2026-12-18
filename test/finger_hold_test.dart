import 'package:asistente_regalo/core/services/audio_service.dart';
import 'package:asistente_regalo/features/adventure/adventure_controller.dart';
import 'package:asistente_regalo/features/lie_detector/finger_hold_scanner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() => AudioService.instance.enabled = false);
  testWidgets('móvil: mantener el dedo completa el escáner', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: FingerHoldScannerScreen(controller: AdventureController()),
      ),
    );
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 300));
      if (find.text('Mantén el dedo aquí').evaluate().isNotEmpty) break;
      await tester.tapAt(const Offset(195, 300));
    }
    expect(find.text('Mantén el dedo aquí'), findsOneWidget);
    final g = await tester.startGesture(const Offset(195, 600));
    for (var i = 0; i < 100 && find.text('COMENZAR').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await g.up();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('COMENZAR'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
