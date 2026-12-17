import 'package:asistente_regalo/core/services/audio_service.dart';
import 'package:asistente_regalo/features/adventure/adventure_controller.dart';
import 'package:asistente_regalo/features/family_captcha/family_captcha_screen.dart';
import 'package:asistente_regalo/core/widgets/animated_dialogue.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() => AudioService.instance.enabled = false);
  testWidgets('captcha: intro centrada y sin desbordes', (tester) async {
    tester.view.physicalSize = const Size(1826, 906);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: FamilyCaptchaScreen(controller: AdventureController())),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final c = tester.getCenter(find.byType(GlassPanel).first);
    expect(c.dx, closeTo(913, 60));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
