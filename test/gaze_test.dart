import 'package:asistente_regalo/core/platform/desktop.dart';
import 'package:asistente_regalo/core/services/audio_service.dart';
import 'package:asistente_regalo/features/family_missions/config/family_missions_strings.dart';
import 'package:asistente_regalo/features/lie_detector/finger_scan.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() => AudioService.instance.enabled = false);

  for (final size in const [Size(1400, 800), Size(800, 600)]) {
    testWidgets('computador: escáner de mirada con un clic $size', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      var done = false;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FingerScanner(
              title: 'T',
              instruction: M.m2Prompt,
              messages: const [(1.0, 'x')],
              doneText: 'listo',
              lifted: const ['y'],
              seconds: 2,
              onComplete: () => done = true,
            ),
          ),
        ),
      );
      expect(find.textContaining('dedo'), findsNothing);
      expect(find.textContaining('mira fijamente'), findsOneWidget);
      await t.tap(find.text('👀 ¡ESTOY MIRANDO!'));
      for (var i = 0; i < 80 && !done; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(done, isTrue);
      await t.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    });
  }

  test('en computador ningún texto de confirmación habla del dedo', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    for (final s in [M.m2Prompt, ...M.briefing]) {
      expect(forDevice(s), isNot(contains('dedo')));
    }
    debugDefaultTargetPlatformOverride = null;
  });
}
