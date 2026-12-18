import 'dart:math';

import 'package:asistente_regalo/core/constants/app_config.dart';
import 'package:asistente_regalo/features/adventure/adventure_controller.dart';
import 'package:asistente_regalo/features/family_captcha/captcha_controller.dart';
import 'package:asistente_regalo/features/gift_selection/runaway_button.dart';
import 'package:asistente_regalo/features/nutella_game/nutella_game_controller.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  captchaInstantTests();
  group('Botón fugitivo', () {
    test('escapa 5 veces y se activa en el sexto contacto', () {
      final l = RunawayLogic(escapes: 5);
      for (var i = 0; i < 5; i++) {
        expect(l.canSelect, isFalse);
        expect(l.onPointerDown(), i);
      }
      expect(l.attempts, 5);
      expect(l.canSelect, isTrue);
      expect(l.onPointerDown(), isNull);
      expect(l.attempts, 5);
    });

    test('posiciones seguras: dentro del área y sin solapar otros botones', () {
      const arena = Size(700, 360);
      const btn = Size(290, 85);
      final avoid = [const Offset(0, 130) & btn, const Offset(0, 260) & btn];
      final rnd = Random(1);
      var cur = Offset.zero;
      for (var i = 0; i < 300; i++) {
        final p = pickSafeSpot(
          arena: arena,
          button: btn,
          avoid: avoid,
          current: cur,
          rnd: rnd,
        );
        final r = p & btn;
        expect(r.left, greaterThanOrEqualTo(0));
        expect(r.top, greaterThanOrEqualTo(0));
        expect(r.right, lessThanOrEqualTo(arena.width));
        expect(r.bottom, lessThanOrEqualTo(arena.height));
        for (final a in avoid) {
          expect(r.overlaps(a), isFalse);
        }
        cur = p;
      }
    });
  });

  group('CAPTCHA', () {
    CaptchaController sel(List<String> ids) {
      final c = CaptchaController();
      ids.forEach(c.toggle);
      return c;
    }

    test('metadatos: Osmany aparece en las fotos 2, 6 y 7', () {
      expect(CaptchaController().correctIds, {'foto2', 'foto7', 'foto6'});
    });

    test('respuesta correcta', () {
      expect(sel(['foto7', 'foto2', 'foto6']).verify(), CaptchaResult.correct);
    });

    test('solo Agustina, solo mamá, todas, incompleta y vacía', () {
      expect(sel(['foto1', 'foto9']).verify(), CaptchaResult.wrong);
      expect(sel(['foto3']).verify(), CaptchaResult.wrong);
      expect(sel(familyPhotoIds()).verify(), CaptchaResult.all);
      expect(sel(['foto2', 'foto7']).verify(), CaptchaResult.incomplete);
      expect(sel(['foto2', 'foto1']).verify(), CaptchaResult.wrong);
      expect(sel([]).verify(), CaptchaResult.empty);
    });

    test(
      'vacía no cuenta como intento y la incompleta conserva la selección',
      () {
        final c = CaptchaController();
        c.verify();
        expect(c.failedAttempts, 0);
        c.toggle('foto2');
        c.verify();
        expect(c.failedAttempts, 1);
        expect(c.selected, {'foto2'});
        c.toggle('foto1');
        c.toggle('foto2');
        c.verify(); // solo Agustina: se limpia
        expect(c.selected, isEmpty);
      },
    );

    test('pistas: a los 3 fallos aparece la pista y a los 5 la ayuda', () {
      final c = CaptchaController();
      for (var i = 0; i < 5; i++) {
        expect(c.hintVisible, i >= 3);
        expect(c.assistActive, isFalse);
        c.toggle('foto3');
        c.verify();
      }
      expect(c.hintVisible, isTrue);
      expect(c.assistActive, isTrue);
      expect(c.missingCorrect, c.correctIds);
    });
  });

  group('Navegación', () {
    test('recorre todas las etapas hasta el final y evita dobles avances', () {
      final c = AdventureController();
      for (final s in AdventureStage.values.sublist(
        0,
        AdventureStage.values.length - 1,
      )) {
        expect(c.stage, s);
        expect(c.advance(s), isTrue);
        expect(c.advance(s), isFalse); // doble toque ignorado
      }
      expect(c.stage, AdventureStage.christmasEnding);
      expect(c.advance(AdventureStage.christmasEnding), isFalse);
    });

    test('dificultad: tras dos derrotas se facilita', () {
      final c = AdventureController();
      expect(c.currentDifficulty, Difficulty.normal);
      c.registerLoss();
      expect(c.currentDifficulty, Difficulty.normal);
      c.registerLoss();
      expect(c.currentDifficulty, Difficulty.easy);
      c.difficulty = Difficulty.veryEasy;
      expect(c.currentDifficulty, Difficulty.veryEasy);
    });
  });

  group('Motor del minijuego', () {
    NutellaEngine engine({Difficulty d = Difficulty.normal, int seed = 1}) =>
        NutellaEngine(
          config: GameConfig(),
          difficulty: d,
          random: Random(seed),
          width: 1000,
          height: 600,
        );

    test('puntos por objeto', () {
      expect(ItemKind.nutella.points, 10);
      expect(ItemKind.mic.points, 15);
      expect(ItemKind.gamepad.points, 20);
      expect(ItemKind.star.points, 50);
      expect(ItemKind.soap.points, -10);
      expect(ItemKind.shower.points, -20);
    });

    test('atrapa objetos positivos una única vez y los elimina', () {
      final e = engine();
      final it = e.spawnItem(ItemKind.star, e.basketX, y: e.basketTop - 40);
      var catches = 0;
      e.onCatch = (_, _) => catches++;
      e.update(0.2);
      expect(e.score, 50);
      expect(catches, 1);
      expect(e.items.contains(it), isFalse);
    });

    test('la puntuación nunca es negativa', () {
      final e = engine();
      e.spawnItem(ItemKind.shower, e.basketX, y: e.basketTop - 40);
      e.update(0.2);
      expect(e.score, 0);
    });

    test('fuera de la cesta el objeto cae y se elimina', () {
      final e = engine();
      e.cfg
        ..p1IntervalMin = 999
        ..p1IntervalMax = 999;
      e.setBasketX(100);
      e.spawnItem(ItemKind.nutella, 900, y: 0);
      e.update(0.01);
      for (var i = 0; i < 60; i++) {
        e.update(0.1);
      }
      expect(e.score, 0);
      expect(
        e.items.where((i) => i.kind == ItemKind.nutella && i.x == 900),
        isEmpty,
      );
    });

    test('la cesta también sube con el dedo y atrapa a esa altura', () {
      final e = engine();
      e.setBasketX(200);
      e.setBasketTop(e.height * 0.4);
      expect(e.basketTop, closeTo(e.height * 0.4, 1));
      e.spawnItem(ItemKind.mic, 200, y: e.basketTop - 60, fall: 0.5);
      for (var i = 0; i < 20; i++) {
        e.update(0.05);
      }
      expect(e.score, 15);
      e.setBasketTop(-500);
      expect(e.basketTop, greaterThanOrEqualTo(0));
      e.setBasketTop(99999);
      expect(e.basketTop, lessThan(e.height));
    });

    test('un tirón de FPS no atraviesa la cesta', () {
      final e = engine();
      e.spawnItem(ItemKind.mic, e.basketX, y: e.basketTop - 200, fall: 0.5);
      e.update(0.5); // un solo frame enorme
      expect(e.score, 15);
    });

    test('la cesta no sale de la pantalla', () {
      final e = engine();
      e.moveBasket(-5000);
      expect(e.basketX, e.basketW / 2);
      e.moveBasket(99999);
      expect(e.basketX, 1000 - e.basketW / 2);
    });

    test('tres Nutellas consecutivas disparan el mensaje', () {
      final e = engine();
      var streak = 0;
      e.onNutellaStreak = () => streak++;
      for (var i = 0; i < 3; i++) {
        e.spawnItem(ItemKind.nutella, e.basketX, y: e.basketTop - 30);
        e.update(0.1);
      }
      expect(streak, 1);
    });

    test('alerta de ducha con 10 s restantes, pausa y reanuda', () {
      final e = engine();
      var alerts = 0;
      e.onAlert = () => alerts++;
      for (var i = 0; i < 40 * 60; i++) {
        e.update(1 / 60);
        if (e.awaitingAlert) break;
      }
      expect(alerts, 1);
      expect(e.awaitingAlert, isTrue);
      expect(e.timeLeft, closeTo(10, 0.001));
      final t = e.elapsed;
      e.update(1); // pausado
      expect(e.elapsed, t);
      e.resumeAfterAlert();
      e.update(1);
      expect(e.elapsed, greaterThan(t));
      expect(alerts, 1);
      expect(e.phase, 3);
    });

    test('victoria y derrota se deciden con la puntuación final', () {
      for (final win in [true, false]) {
        final e = engine();
        var finished = 0;
        e.onFinish = () => finished++;
        e.score = win ? 150 : 140;
        while (!e.finished) {
          e.update(0.1);
          if (e.awaitingAlert) e.resumeAfterAlert();
          e.items.clear(); // aísla la puntuación del azar
        }
        expect(finished, 1);
        expect(e.elapsed, 45);
        expect(e.won, win);
      }
    });

    test('no termina al llegar a 150: dura los 45 segundos', () {
      final e = engine();
      e.score = 500;
      e.update(1);
      expect(e.finished, isFalse);
    });

    test('dificultad fácil: cesta más ancha y menos obstáculos', () {
      final n = engine();
      final easy = engine(d: Difficulty.easy);
      expect(easy.basketW, greaterThan(n.basketW));
      int obstacles(NutellaEngine e) {
        var c = 0;
        for (var i = 0; i < 4000; i++) {
          e.items.clear();
          e.update(0.9);
          c += e.items.where((x) => !x.kind.positive).length;
          if (e.awaitingAlert) e.resumeAfterAlert();
          if (e.finished) break;
        }
        return c;
      }

      expect(obstacles(easy), lessThan(obstacles(n)));
    });

    test('reiniciar crea un motor limpio', () {
      final e = engine();
      e.update(5);
      final f = engine();
      expect(f.score, 0);
      expect(f.elapsed, 0);
      expect(f.items, isEmpty);
    });
  });
}

List<String> familyPhotoIds() => List.generate(9, (i) => 'foto${i + 1}');

void captchaInstantTests() {
  test('captcha: foto que no es de Osmany falla al instante y limpia', () {
    final c = CaptchaController();
    expect(c.tap('foto2'), isNull);
    final wrong = c.photos.firstWhere((p) => !c.correctIds.contains(p.id)).id;
    expect(c.tap(wrong), isNotNull);
    expect(c.tap(wrong), isNot(CaptchaResult.correct));
    expect(c.failedAttempts, greaterThanOrEqualTo(1));
  });
  test('captcha: acierta solo al marcar todas las de Osmany', () {
    final c = CaptchaController();
    final ids = c.correctIds.toList();
    for (final id in ids.take(ids.length - 1)) {
      expect(c.tap(id), isNull);
    }
    expect(c.tap(ids.last), CaptchaResult.correct);
    expect(c.failedAttempts, 0);
  });
}
