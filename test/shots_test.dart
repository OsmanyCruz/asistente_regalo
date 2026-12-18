// Capturas de pantalla para revisar el diseño responsive.
// Uso: SHOTS_DIR=<carpeta> flutter test test/shots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:asistente_regalo/core/constants/app_strings.dart';
import 'package:asistente_regalo/core/services/audio_service.dart';
import 'package:asistente_regalo/core/widgets/animated_button.dart';
import 'package:asistente_regalo/core/widgets/animated_dialogue.dart';
import 'package:asistente_regalo/features/adventure/adventure_controller.dart';
import 'package:asistente_regalo/features/adventure/adventure_screen.dart';
import 'package:asistente_regalo/core/services/mic_service.dart';
import 'package:asistente_regalo/features/debug/dev_hooks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _font(String family, String path) async {
  final l = FontLoader(family)..addFont(rootBundle.load(path));
  await l.load();
}

Future<void> _shot(WidgetTester tester, String name) async {
  final dir = Platform.environment['SHOTS_DIR']!;
  final ro = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('shot')),
  );
  await tester.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 1);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

const _sizes = {
  'phoneP': Size(390, 844),
  'phoneL': Size(844, 390),
  'tablet': Size(1024, 768),
};

void main() {
  final enabled = Platform.environment['SHOTS_DIR'] != null;
  final only = Platform.environment['SHOTS_ONLY'];
  setUpAll(() async {
    AudioService.instance.enabled = false;
    await _font('Fredoka', 'assets/fonts/Fredoka.ttf');
    await _font('Nunito', 'assets/fonts/Nunito.ttf');
  });

  for (final st in AdventureStage.values) {
    if (only != null && !only.split(',').contains(st.name)) continue;
    for (final e in _sizes.entries) {
      final sz = Platform.environment['SHOTS_SIZES'];
      if (sz != null && !sz.split(',').contains(e.key)) continue;
      testWidgets('shot ${st.name} ${e.key}', skip: !enabled, (tester) async {
        MicService.create = () => FakeMicService('voice');
        DevHooks.momPhase = Platform.environment['SHOTS_MOM'];
        DevHooks.identityPhase = Platform.environment['SHOTS_ID'];
        DevHooks.gamePhase = Platform.environment['SHOTS_GAME'];
        DevHooks.challengePhase = Platform.environment['SHOTS_CH'];
        tester.view.physicalSize = e.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          RepaintBoundary(
            key: const ValueKey('shot'),
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              home: AdventureScreen(controller: AdventureController(start: st)),
            ),
          ),
        );
        for (var k = 0; k <= 12; k++) {
          for (var i = 0; i < 25; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          if (Platform.environment['SHOTS_ALL'] != null ||
              k == 0 ||
              k == 3 ||
              k == 7 ||
              k == 12) {
            await _shot(tester, '${st.name}_${e.key}_$k');
          }
          final ready = find.text(S.ready);
          if (ready.evaluate().isNotEmpty) {
            await tester.tap(ready.first, warnIfMissed: false);
          }
          final n = find.byType(Narrator);
          if (n.evaluate().isNotEmpty &&
              (k.isEven || find.byType(BounceButton).evaluate().isEmpty)) {
            await tester.tap(n.first, warnIfMissed: false);
          } else {
            final b = find.byType(BounceButton);
            if (b.evaluate().isNotEmpty) {
              await tester.tap(b.first, warnIfMissed: false);
            }
          }
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      });
    }
  }
}
