import 'package:asistente_regalo/core/constants/app_strings.dart';
import 'package:asistente_regalo/core/services/audio_service.dart';
import 'package:asistente_regalo/core/services/mic_service.dart';
import 'package:asistente_regalo/core/widgets/animated_dialogue.dart';
import 'package:asistente_regalo/features/adventure/adventure_controller.dart';
import 'package:asistente_regalo/features/debug/dev_hooks.dart';
import 'package:asistente_regalo/features/lie_detector/finger_scan.dart';
import 'package:asistente_regalo/features/lie_detector/identity_screen.dart';
import 'package:asistente_regalo/features/lie_detector/mom_detector_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _tapNarrators(
  WidgetTester t,
  bool Function() until,
  int max,
) async {
  for (var i = 0; i < max && !until(); i++) {
    await t.pump(const Duration(milliseconds: 300));
    final n = find.byType(Narrator);
    if (n.evaluate().isNotEmpty) await t.tap(n.first, warnIfMissed: false);
  }
}

Future<void> _pumpApp(WidgetTester t, Widget home) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: home));
}

void main() {
  setUpAll(() => AudioService.instance.enabled = false);

  group('verificación de identidad', () {
    testWidgets('escáner: solo avanza con el dedo, conserva el progreso', (
      t,
    ) async {
      final c = AdventureController(start: AdventureStage.fingerprintScanner);
      await _pumpApp(t, IdentityScreen(controller: c));
      await _tapNarrators(
        t,
        () => find.byType(FingerScanner).evaluate().isNotEmpty,
        200,
      );
      expect(find.byType(FingerScanner), findsOneWidget);
      expect(find.text(S.identityTitle), findsOneWidget);
      final st = t.state<FingerScannerState>(find.byType(FingerScanner));
      // sin dedo no avanza
      await t.pump(const Duration(seconds: 2));
      expect(st.progress, 0);
      // con dedo avanza
      final g = await t.startGesture(const Offset(195, 600));
      for (var i = 0; i < 15; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      final p1 = st.progress;
      expect(p1, greaterThan(0.1));
      // al levantar conserva y avisa
      await g.up();
      await t.pump(const Duration(milliseconds: 400));
      expect(st.progress, closeTo(p1, 0.02));
      expect(find.textContaining('¿A dónde va ese dedito?'), findsOneWidget);
      await t.pump(const Duration(seconds: 2));
      expect(st.progress, closeTo(p1, 0.02));
      // continúa y completa
      final g2 = await t.startGesture(const Offset(195, 600));
      for (var i = 0; i < 80 && !st.completed; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      await g2.up();
      expect(st.completed, isTrue);
      await _tapNarrators(
        t,
        () => find.text(S.toldYou).evaluate().isNotEmpty,
        120,
      );
      await t.pump(const Duration(seconds: 3));
      expect(find.text(S.toldYou), findsOneWidget);
      await t.tap(find.text(S.toldYou));
      await t.pump(const Duration(seconds: 1));
      expect(c.stage, AdventureStage.momDetector);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });

    testWidgets('dos dedos no aceleran el escáner', (t) async {
      DevHooks.identityPhase = 'scan';
      final c = AdventureController(start: AdventureStage.fingerprintScanner);
      await _pumpApp(t, IdentityScreen(controller: c));
      await t.pump(const Duration(milliseconds: 300));
      final st = t.state<FingerScannerState>(find.byType(FingerScanner));
      final a = await t.startGesture(const Offset(150, 600));
      final b = await t.startGesture(const Offset(250, 600));
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      // 1 s a 6 s de duración ≈ 0,17 (no ≈ 0,33)
      expect(st.progress, lessThan(0.25));
      await a.up();
      await b.up();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  });

  group('detector de mamá', () {
    tearDown(() {
      DevHooks.momPhase = null;
      DevHooks.micMode.value = null;
    });

    testWidgets('voz detectada: libera el micrófono y confirma a mamá', (
      t,
    ) async {
      var created = 0;
      FakeMicService? mic;
      MicService.create = () {
        created++;
        return mic = FakeMicService('voice');
      };
      DevHooks.momPhase = 'prepare';
      final c = AdventureController(start: AdventureStage.momDetector);
      await _pumpApp(t, MomDetectorScreen(controller: c));
      await _tapNarrators(
        t,
        () => find.text(S.activate).evaluate().isNotEmpty,
        100,
      );
      await t.pump(const Duration(seconds: 1));
      // el micrófono no se enciende antes de pulsar el botón
      expect(created, 0);
      await t.tap(find.text(S.activate));
      await t.pump(const Duration(milliseconds: 200));
      expect(created, 1);
      expect(AudioService.instance.sfxBlocked, isTrue);
      for (
        var i = 0;
        i < 80 && find.byType(FingerScanner).evaluate().isEmpty;
        i++
      ) {
        await t.pump(const Duration(milliseconds: 200));
        final n = find.byType(Narrator);
        if (n.evaluate().isNotEmpty) await t.tap(n.first, warnIfMissed: false);
      }
      expect(mic!.stopped, isTrue);
      expect(AudioService.instance.sfxBlocked, isFalse);
      expect(find.byType(FingerScanner), findsOneWidget);
      expect(find.text(S.momScanTitle), findsOneWidget);
      // escáner de mamá: se completa
      DevHooks.completeScan.value++;
      await t.pump(const Duration(seconds: 4));
      await _tapNarrators(
        t,
        () => find.text(S.locateGift).evaluate().isNotEmpty,
        250,
      );
      await t.pump(const Duration(seconds: 2));
      await t.tap(find.text(S.locateGift));
      await t.pump(const Duration(seconds: 1));
      expect(c.stage, AdventureStage.giftLocation);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });

    testWidgets('permiso denegado: alternativa sin errores', (t) async {
      MicService.create = () => FakeMicService('denied');
      DevHooks.momPhase = 'prepare';
      final c = AdventureController(start: AdventureStage.momDetector);
      await _pumpApp(t, MomDetectorScreen(controller: c));
      await _tapNarrators(
        t,
        () => find.text(S.activate).evaluate().isNotEmpty,
        100,
      );
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text(S.activate));
      await t.pump(const Duration(milliseconds: 300));
      await _tapNarrators(
        t,
        () => find.text(S.momHere).evaluate().isNotEmpty,
        100,
      );
      await t.pump(const Duration(seconds: 1));
      expect(find.text(S.momHere), findsOneWidget);
      await t.tap(find.text(S.momHere));
      await t.pump(const Duration(milliseconds: 500));
      for (
        var i = 0;
        i < 60 && find.byType(FingerScanner).evaluate().isEmpty;
        i++
      ) {
        await t.pump(const Duration(milliseconds: 300));
        final n = find.byType(Narrator);
        if (n.evaluate().isNotEmpty) await t.tap(n.first, warnIfMissed: false);
      }
      expect(find.byType(FingerScanner), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });

    testWidgets('en silencio ofrece el botón alternativo a los 12 s', (
      t,
    ) async {
      MicService.create = () => FakeMicService('silence');
      DevHooks.momPhase = 'prepare';
      final c = AdventureController(start: AdventureStage.momDetector);
      await _pumpApp(t, MomDetectorScreen(controller: c));
      await _tapNarrators(
        t,
        () => find.text(S.activate).evaluate().isNotEmpty,
        100,
      );
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text(S.activate));
      for (var i = 0; i < 50; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(find.text(S.momHere), findsNothing);
      for (var i = 0; i < 30; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      await t.pump(const Duration(seconds: 1));
      expect(find.text(S.momHere), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
      expect(AudioService.instance.sfxBlocked, isFalse);
    });
  });
}
