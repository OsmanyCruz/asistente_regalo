import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:asistente_regalo/core/services/audio_service.dart';
import 'package:asistente_regalo/core/widgets/animated_dialogue.dart';
import 'package:asistente_regalo/features/family_missions/config/family_missions_strings.dart';
import 'package:asistente_regalo/features/family_missions/screens/impossible_mission_screen.dart';

void main() {
  setUpAll(() => AudioService.instance.enabled = false);

  for (final bald in [true, false]) {
    for (final size in const [Size(390, 844), Size(844, 390)]) {
      testWidgets('misión 6 completa (calvo=$bald) $size', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        var done = false;
        await t.pumpWidget(
          MaterialApp(
            home: ImpossibleMissionScreen(onComplete: () => done = true),
          ),
        );
        final log = <String>[];
        for (var i = 0; i < 900 && !done; i++) {
          await t.pump(const Duration(milliseconds: 250));
          for (final label in [
            M.m6Ready,
            M.next,
            M.goButton,
            bald ? M.m6Bald : M.m6Accept,
            M.m6Try,
            M.salonDone,
          ]) {
            final b = find.text(label);
            if (b.evaluate().isNotEmpty) {
              log.add(label);
              await t.tap(b.first, warnIfMissed: false);
              await t.pump(const Duration(milliseconds: 50));
            }
          }
          final n = find.byType(Narrator);
          if (n.evaluate().isNotEmpty) {
            await t.tap(n.first, warnIfMissed: false);
          }
          final fs = find.text(M.confirmTitle);
          if (fs.evaluate().isNotEmpty) {
            final g = await t.startGesture(
              t.getCenter(find.byType(Listener).last),
            );
            await t.pump(const Duration(seconds: 3));
            await g.up();
          }
        }
        expect(done, isTrue, reason: 'no terminó. log=$log');
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 1));
      });
    }
  }
}
