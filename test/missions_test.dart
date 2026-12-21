import 'package:asistente_regalo/core/services/audio_service.dart';
import 'package:asistente_regalo/core/widgets/animated_dialogue.dart';
import 'package:asistente_regalo/features/adventure/adventure_controller.dart';
import 'package:asistente_regalo/features/debug/dev_hooks.dart';
import 'package:asistente_regalo/features/family_missions/config/family_missions_strings.dart';
import 'package:asistente_regalo/features/family_missions/family_missions_controller.dart';
import 'package:asistente_regalo/features/family_missions/family_missions_screen.dart';
import 'package:asistente_regalo/features/family_missions/models/mission_status.dart';
import 'package:asistente_regalo/features/family_missions/screens/impossible_mission_screen.dart';
import 'package:asistente_regalo/features/finale/finale_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _tapNarr(WidgetTester t, bool Function() until, int max) async {
  for (var i = 0; i < max && !until(); i++) {
    await t.pump(const Duration(milliseconds: 300));
    final n = find.byType(Narrator);
    if (n.evaluate().isNotEmpty) await t.tap(n.first, warnIfMissed: false);
    for (final label in [M.next, M.goButton]) {
      final b = find.text(label);
      if (b.evaluate().isNotEmpty && !until()) {
        await t.tap(b.first, warnIfMissed: false);
      }
    }
  }
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() => AudioService.instance.enabled = false);

  group('progreso de misiones', () {
    test('solo la primera está disponible y las demás bloqueadas', () {
      final c = FamilyMissionsController();
      expect(c.statusOf(0), MissionStatus.available);
      for (var i = 1; i < 6; i++) {
        expect(c.statusOf(i), MissionStatus.locked);
      }
      expect(c.open(3), isFalse, reason: 'no se puede abrir una bloqueada');
    });

    test('completar desbloquea solo la siguiente y una única vez', () {
      final c = FamilyMissionsController();
      expect(c.open(0), isTrue);
      expect(c.complete(0), isTrue);
      expect(c.complete(0), isFalse, reason: 'sin doble avance');
      expect(c.statusOf(1), MissionStatus.available);
      expect(c.statusOf(2), MissionStatus.locked);
      expect(c.completedCount, 1);
      expect(c.complete(3), isFalse, reason: 'una bloqueada no se completa');
    });

    test('las completadas no se vuelven a bloquear y se llega a 6 de 6', () {
      final c = FamilyMissionsController();
      for (var i = 0; i < 6; i++) {
        expect(c.activeIndex, i);
        c.open(i);
        c.complete(i);
      }
      expect(c.allCompleted, isTrue);
      expect(c.activeIndex, isNull);
      expect(c.completedCount, 6);
    });
  });

  test('orden de las etapas finales', () {
    const tail = [
      AdventureStage.momDetector,
      AdventureStage.giftLocation,
      AdventureStage.santaLetter,
      AdventureStage.familyMissions,
      AdventureStage.finalLocation,
      AdventureStage.emotionalMessage,
      AdventureStage.christmasEnding,
    ];
    final v = AdventureStage.values;
    expect(v.sublist(v.length - tail.length), tail);
    expect(v.map((e) => e.name), isNot(contains('santaClues')));
    final c = AdventureController(start: AdventureStage.santaLetter);
    expect(c.advance(AdventureStage.santaLetter), isTrue);
    expect(c.stage, AdventureStage.familyMissions);
    expect(c.advance(AdventureStage.santaLetter), isFalse);
  });

  for (final size in const [Size(390, 844), Size(844, 390)]) {
    testWidgets('radar 1: se localiza, se bloquea y llega el sobre $size', (
      t,
    ) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final c = AdventureController(start: AdventureStage.giftLocation);
      await t.pumpWidget(MaterialApp(home: FinaleScreen(controller: c)));
      await t.pump(const Duration(seconds: 10));
      expect(find.text(M.located), findsOneWidget);
      await t.pump(const Duration(milliseconds: 1700));
      expect(find.text(M.errorBig), findsOneWidget);
      await _tapNarr(
        t,
        () => find.text(M.openMessage).evaluate().isNotEmpty,
        200,
      );
      await t.pump(const Duration(seconds: 2));
      expect(find.text(M.openMessage), findsOneWidget);
      await t.tap(find.text(M.openMessage));
      await t.pump(const Duration(milliseconds: 500));
      expect(c.stage, AdventureStage.santaLetter);
      await _end(t);
    });

    testWidgets('radar definitivo: desbloqueo y menos de 1 metro $size', (
      t,
    ) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final c = AdventureController(start: AdventureStage.finalLocation);
      await t.pumpWidget(MaterialApp(home: FinaleScreen(controller: c)));
      expect(find.text(M.unlocked), findsOneWidget);
      for (var i = 0; i < 40; i++) {
        await t.pump(const Duration(milliseconds: 500));
      }
      expect(find.text(M.distanceFinal), findsOneWidget);
      for (var i = 0; i < 24; i++) {
        await t.pump(const Duration(milliseconds: 500));
      }
      expect(c.stage, AdventureStage.finalLocation, reason: 'no avanza solo');
      await t.tap(find.text(M.next));
      await t.pump(const Duration(milliseconds: 300));
      expect(c.stage, AdventureStage.emotionalMessage);
      await _end(t);
    });
  }

  testWidgets('misiones: mapa con candados, intento de trampa y misión 1', (
    t,
  ) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final c = AdventureController(start: AdventureStage.familyMissions);
    await t.pumpWidget(MaterialApp(home: FamilyMissionsScreen(controller: c)));
    // Primero se avisa de que cada misión necesita confirmación familiar.
    await _tapNarr(
      t,
      () => find.text(M.briefingButton).evaluate().isNotEmpty,
      100,
    );
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('confirma'), findsNothing);
    await t.tap(find.text(M.briefingButton));
    await t.pump(const Duration(seconds: 1));
    expect(find.text(M.mapTitle), findsOneWidget);
    expect(find.text(M.progress(0)), findsOneWidget);
    // Un regalo bloqueado no revela nada y responde con la broma.
    await t.tap(find.byKey(const ValueKey('mission-gift-3')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('trampa'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
    // Misión 1 disponible.
    await t.tap(find.byKey(const ValueKey('mission-gift-0')));
    await t.pump(const Duration(milliseconds: 300));
    await _tapNarr(t, () => find.text(M.done).evaluate().isNotEmpty, 120);
    await t.pump(const Duration(seconds: 2));
    expect(find.text(M.done), findsOneWidget);
    await _end(t);
  });

  testWidgets('mapa completo: 6 de 6 y avanza al radar definitivo', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    DevHooks.missionStart = 'all';
    final c = AdventureController(start: AdventureStage.familyMissions);
    await t.pumpWidget(MaterialApp(home: FamilyMissionsScreen(controller: c)));
    await t.pump(const Duration(seconds: 1));
    expect(find.text(M.progress(6)), findsOneWidget);
    for (var i = 0; i < 40; i++) {
      await t.pump(const Duration(milliseconds: 500));
    }
    expect(c.stage, AdventureStage.familyMissions, reason: 'no avanza solo');
    await t.tap(find.text(M.next));
    await t.pump(const Duration(milliseconds: 300));
    expect(c.stage, AdventureStage.finalLocation);
    await _end(t);
  });

  for (final start in const ['m2', 'm3', 'm4', 'm5']) {
    for (final size in const [Size(390, 844), Size(844, 390)]) {
      testWidgets('misión $start abre sin desbordes $size', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        DevHooks.missionStart = start;
        final c = AdventureController(start: AdventureStage.familyMissions);
        await t.pumpWidget(
          MaterialApp(home: FamilyMissionsScreen(controller: c)),
        );
        for (var i = 0; i < 80; i++) {
          await t.pump(const Duration(milliseconds: 300));
          final n = find.byType(Narrator);
          if (n.evaluate().isNotEmpty) {
            await t.tap(n.first, warnIfMissed: false);
          }
        }
        expect(tester(t), isNull);
        await _end(t);
      });
    }
  }

  group('cachipún', () {
    testWidgets('perder y empatar vuelven al marcador; ganar pide al tío', (
      t,
    ) async {
      t.view.physicalSize = const Size(844, 390);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      DevHooks.missionStart = 'm5';
      final c = AdventureController(start: AdventureStage.familyMissions);
      await t.pumpWidget(
        MaterialApp(home: FamilyMissionsScreen(controller: c)),
      );
      await _tapNarr(t, () => find.text(M.m5Next).evaluate().isNotEmpty, 300);
      await t.pump(const Duration(seconds: 3));
      expect(find.text(M.m5Big), findsOneWidget);
      await t.tap(find.text(M.m5Next));
      await t.pump(const Duration(seconds: 1));
      await _tapNarr(t, () => find.text(M.m5Start).evaluate().isNotEmpty, 300);
      await t.pump(const Duration(seconds: 3));
      await t.tap(find.text(M.m5Start));
      await t.pump(const Duration(seconds: 1));
      expect(find.text(M.round(1)), findsOneWidget);
      await t.tap(find.text(M.lost));
      await t.pump(const Duration(seconds: 1));
      await _tapNarr(t, () => find.text(M.another).evaluate().isNotEmpty, 100);
      await t.pump(const Duration(seconds: 2));
      await t.tap(find.text(M.another));
      await t.pump(const Duration(seconds: 1));
      expect(find.text(M.round(2)), findsOneWidget);
      await t.tap(find.text(M.tie));
      await t.pump(const Duration(seconds: 1));
      await _tapNarr(
        t,
        () => find.text(M.tieButton).evaluate().isNotEmpty,
        100,
      );
      await t.pump(const Duration(seconds: 2));
      await t.tap(find.text(M.tieButton));
      await t.pump(const Duration(seconds: 1));
      expect(find.text(M.round(3)), findsOneWidget);
      await t.tap(find.text(M.won));
      await t.pump(const Duration(seconds: 1));
      expect(find.text(M.champion), findsOneWidget);
      await _end(t);
    });
  });

  group('misión 6', () {
    Future<void> reveal(WidgetTester t, ImpossiblePhase p) async {
      t.view.physicalSize = const Size(844, 390);
      t.view.devicePixelRatio = 1;
      var done = 0;
      await t.pumpWidget(
        MaterialApp(
          home: ImpossibleMissionScreen(onComplete: () => done++, initial: p),
        ),
      );
      await t.pump(const Duration(seconds: 3));
    }

    testWidgets('«misión aceptada» va directo a la peluquería', (t) async {
      addTearDown(t.view.reset);
      await reveal(t, ImpossiblePhase.reveal);
      expect(find.text(M.m6Reveal), findsOneWidget);
      await t.tap(find.text(M.m6Accept));
      await t.pump(const Duration(seconds: 1));
      expect(find.text(M.salon), findsOneWidget);
      expect(find.text(M.m6Error), findsNothing);
      await _end(t);
    });

    testWidgets('«pero si es calvo» pasa por el error 404 y luego peluquería', (
      t,
    ) async {
      addTearDown(t.view.reset);
      await reveal(t, ImpossiblePhase.reveal);
      await t.tap(find.text(M.m6Bald));
      await t.pump(const Duration(seconds: 1));
      await _tapNarr(t, () => find.text(M.m6Error).evaluate().isNotEmpty, 60);
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text(M.m6Error), findsOneWidget);
      await _tapNarr(t, () => find.text(M.m6Try).evaluate().isNotEmpty, 150);
      await t.pump(const Duration(seconds: 2));
      await t.tap(find.text(M.m6Try));
      await t.pump(const Duration(seconds: 1));
      expect(find.text(M.salon), findsOneWidget);
      await _end(t);
    });

    testWidgets('antes de la revelación no hay nada de pelo ni de Osmany', (
      t,
    ) async {
      addTearDown(t.view.reset);
      await reveal(t, ImpossiblePhase.warning);
      for (var i = 0; i < 40; i++) {
        await t.pump(const Duration(milliseconds: 300));
        final n = find.byType(Narrator);
        if (find.text(M.m6Reveal).evaluate().isNotEmpty) break;
        for (final w in ['Osmany', 'peine', 'tijera', 'cabello', 'calvo']) {
          expect(find.textContaining(w), findsNothing);
        }
        if (n.evaluate().isNotEmpty) await t.tap(n.first, warnIfMissed: false);
        final ready = find.text(M.m6Ready);
        if (ready.evaluate().isNotEmpty) await t.tap(ready);
      }
      await _end(t);
    });
  });

  testWidgets('desenlace emotivo termina en el final', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final c = AdventureController(start: AdventureStage.emotionalMessage);
    await t.pumpWidget(MaterialApp(home: FinaleScreen(controller: c)));
    await _tapNarr(t, () => find.text(M.loveYou).evaluate().isNotEmpty, 200);
    expect(find.text(M.loveYou), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
    expect(c.stage, AdventureStage.emotionalMessage, reason: 'no avanza solo');
    await t.tap(find.text(M.next));
    await t.pump(const Duration(milliseconds: 300));
    expect(c.stage, AdventureStage.christmasEnding);
    await _end(t);
  });
}

Object? tester(WidgetTester t) => t.takeException();
