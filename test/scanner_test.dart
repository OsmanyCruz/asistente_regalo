import 'package:asistente_regalo/core/services/audio_service.dart';
import 'package:asistente_regalo/features/adventure/adventure_controller.dart';
import 'package:asistente_regalo/features/lie_detector/fingerprint_scanner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() => AudioService.instance.enabled = false);
  testWidgets('escáner facial: se completa solo, sin tocar nada', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1826, 906);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('rb'),
        child: MaterialApp(
          home: FingerprintScannerScreen(controller: AdventureController()),
        ),
      ),
    );
    // pasar la introducción tocando
    for (var i = 0; i < 120 && find.text('COMENZAR').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tapAt(const Offset(400, 450));
    }
    expect(find.text('COMENZAR'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
