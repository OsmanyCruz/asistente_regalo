import 'package:asistente_regalo/app.dart';
import 'package:asistente_regalo/core/services/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() => AudioService.instance.enabled = false);

  for (final size in const [Size(390, 844), Size(844, 390)]) {
    testWidgets('splash: carga, muestra el botón y entra al juego $size', (
      t,
    ) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const GiftApp());
      expect(find.textContaining('Preparando'), findsOneWidget);
      for (var i = 0; i < 300; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await t.pump(const Duration(milliseconds: 100));
        if (find.textContaining('TOCA PARA COMENZAR').evaluate().isNotEmpty) {
          break;
        }
      }
      expect(find.textContaining('TOCA PARA COMENZAR'), findsOneWidget);
      await t.tap(find.textContaining('TOCA PARA COMENZAR'));
      await t.pump(const Duration(seconds: 2));
      expect(find.textContaining('¡Hola, Agustina!'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  }
}
