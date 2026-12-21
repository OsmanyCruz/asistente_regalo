import 'package:asistente_regalo/core/constants/app_strings.dart';
import 'package:asistente_regalo/core/services/audio_service.dart';
import 'package:asistente_regalo/core/widgets/animated_dialogue.dart';
import 'package:asistente_regalo/features/adventure/adventure_controller.dart';
import 'package:asistente_regalo/features/debug/dev_hooks.dart';
import 'package:asistente_regalo/features/nutella_game/challenge_screen.dart';
import 'package:asistente_regalo/features/nutella_game/nutella_game_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _tap(WidgetTester t, bool Function() until, int max) async {
  for (var i = 0; i < max && !until(); i++) {
    await t.pump(const Duration(milliseconds: 300));
    final n = find.byType(Narrator);
    if (n.evaluate().isNotEmpty) await t.tap(n.first, warnIfMissed: false);
    final b = find.text('➜ SEGUIR');
    if (b.evaluate().isNotEmpty && !until()) {
      await t.tap(b.first, warnIfMissed: false);
    }
  }
}

void main() {
  setUpAll(() => AudioService.instance.enabled = false);

  test('el orden de las etapas es el nuevo', () {
    const order = [
      AdventureStage.giftSelection,
      AdventureStage.familyCaptcha,
      AdventureStage.gameChallenge,
      AdventureStage.gameIntroduction,
      AdventureStage.gamePlaying,
      AdventureStage.gameResult,
      AdventureStage.fingerprintScanner,
      AdventureStage.momDetector,
      AdventureStage.giftLocation,
    ];
    final v = AdventureStage.values;
    for (var i = 0; i < order.length; i++) {
      expect(v[i], order[i]);
    }
    final c = AdventureController(start: AdventureStage.familyCaptcha);
    expect(c.advance(AdventureStage.familyCaptcha), isTrue);
    expect(c.stage, AdventureStage.gameChallenge);
    expect(sceneKeyFor(AdventureStage.gameIntroduction), 'game');
    expect(sceneKeyFor(AdventureStage.gameResult), 'game');
  });

  testWidgets('desafío: sospecha → idea → reto → intro del juego', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final c = AdventureController(start: AdventureStage.gameChallenge);
    await t.pumpWidget(MaterialApp(home: ChallengeScreen(controller: c)));
    await _tap(t, () => find.text(S.challengeEasy).evaluate().isNotEmpty, 300);
    await t.pump(const Duration(seconds: 1));
    expect(find.text(S.challengeEasy), findsOneWidget);
    await t.tap(find.text(S.challengeEasy));
    await t.pump(const Duration(seconds: 1));
    expect(c.stage, AdventureStage.gameIntroduction);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('victoria: celebra, duda y lleva a la huella (no al regalo)', (
    t,
  ) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    DevHooks.gamePhase = 'win';
    final c = AdventureController(start: AdventureStage.gameResult);
    await t.pumpWidget(MaterialApp(home: NutellaGameScreen(controller: c)));
    await _tap(t, () => find.text(S.again).evaluate().isNotEmpty, 300);
    await t.pump(const Duration(seconds: 2));
    expect(find.text(S.again), findsOneWidget);
    await t.tap(find.text(S.again));
    await t.pump(const Duration(seconds: 1));
    expect(c.stage, AdventureStage.fingerprintScanner);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  for (final size in const [Size(390, 844), Size(844, 390)]) {
    testWidgets('giro y participantes sin desbordes $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      DevHooks.gamePhase = 'twist';
      final c = AdventureController(start: AdventureStage.gameResult);
      await t.pumpWidget(MaterialApp(home: NutellaGameScreen(controller: c)));
      await _tap(t, () => find.text(S.again).evaluate().isNotEmpty, 300);
      await t.pump(const Duration(seconds: 2));
      expect(find.text(S.again), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  }
}
