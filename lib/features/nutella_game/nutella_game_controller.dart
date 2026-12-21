import 'dart:math' as math;

import '../../core/constants/app_config.dart';

enum ItemKind { nutella, mic, gamepad, star, soap, shower }

extension ItemKindX on ItemKind {
  int get points => switch (this) {
    ItemKind.nutella => 10,
    ItemKind.mic => 15,
    ItemKind.gamepad => 20,
    ItemKind.star => 50,
    ItemKind.soap => -10,
    ItemKind.shower => -20,
  };
  bool get positive => points > 0;
}

class FallingItem {
  FallingItem(this.id, this.kind, this.x, this.y, this.vy);
  final int id;
  final ItemKind kind;
  double x;
  double y;
  double vy;
  double age = 0;
  bool caught = false;
}

class FloatText {
  FloatText(this.text, this.x, this.y, this.good);
  final String text;
  final double x;
  double y;
  final bool good;
  double age = 0;
}

class Particle {
  Particle(this.x, this.y, this.vx, this.vy, this.colorIndex);
  double x, y, vx, vy;
  final int colorIndex;
  double life = 0.6;
}

extension DifficultyX on Difficulty {
  double get basketScale => switch (this) {
    Difficulty.normal => 1.0,
    Difficulty.easy => 1.25,
    Difficulty.veryEasy => 1.5,
  };
  double get speedScale => switch (this) {
    Difficulty.normal => 1.0,
    Difficulty.easy => 0.85,
    Difficulty.veryEasy => 0.7,
  };
  double get obstacleScale => switch (this) {
    Difficulty.normal => 1.0,
    Difficulty.easy => 0.7,
    Difficulty.veryEasy => 0.4,
  };
  double get starScale => switch (this) {
    Difficulty.normal => 1.0,
    Difficulty.easy => 1.5,
    Difficulty.veryEasy => 2.0,
  };
}

/// Motor del minijuego: lógica pura, sin Flutter (testeable).
class NutellaEngine {
  NutellaEngine({
    GameConfig? config,
    this.difficulty = Difficulty.normal,
    math.Random? random,
    required this.width,
    required this.height,
  }) : cfg = config ?? GameConfig.live,
       _rnd = random ?? math.Random() {
    basketX = width / 2;
    _spawnTimer = 0.5;
  }

  final GameConfig cfg;
  final Difficulty difficulty;
  final math.Random _rnd;
  double width;
  double height;

  final List<FallingItem> items = [];
  final List<FloatText> popups = [];
  final List<Particle> particles = [];

  double elapsed = 0;
  int score = 0;
  bool finished = false;
  bool awaitingAlert = false;
  bool alertShown = false;
  double basketX = 0;
  int nutellaStreak = 0;
  int consecutiveObstacles = 0;
  int _nextId = 0;
  double _spawnTimer = 0;

  void Function(ItemKind kind, int delta)? onCatch;
  void Function()? onNutellaStreak;
  void Function()? onAlert;
  void Function()? onFinish;

  // ---------------------------------------------------------------- medidas

  /// En vertical (móvil) el campo es estrecho: objetos y cesta se agrandan.
  double get _boost => height > width * 1.05 ? 1.6 : 1.0;

  // En pantallas anchas (escritorio) se limitan los tamaños: el móvil se ve
  // bien y en escritorio la cesta y los objetos salían gigantes.
  static const _maxItem = 80.0;
  static const _maxBasket = 190.0;

  double get itemSize =>
      math.min(math.min(width * 0.085 * _boost, height * 0.17), _maxItem);
  double get basketW => math.min(
    width * cfg.basketFraction * difficulty.basketScale * _boost,
    _maxBasket,
  );
  double get basketH => basketW * 0.62;
  double get _floorTop => height - basketH - height * 0.035;

  /// Altura de la cesta: por defecto abajo; sigue al dedo en vertical también.
  double? _topY;
  double get basketTop => _topY ?? _floorTop;
  double get timeLeft => math.max(0, cfg.duration - elapsed);
  bool get won => score >= cfg.target;

  /// 1 = calma, 2 = aceleración, 3 = lluvia de duchas.
  int get phase => elapsed >= cfg.phase2End
      ? 3
      : elapsed >= cfg.phase1End
      ? 2
      : 1;

  // ---------------------------------------------------------------- control

  void moveBasket(double dx) => setBasketX(basketX + dx);

  /// Coloca la cesta con su borde superior en [y] (dentro de la pantalla).
  void setBasketTop(double y) {
    final minTop = height * 0.04;
    _topY = y.clamp(minTop, math.max(minTop, _floorTop)).toDouble();
  }

  void setBasketX(double x) {
    final half = basketW / 2;
    basketX = x.clamp(half, math.max(half, width - half)).toDouble();
  }

  void resize(double w, double h) {
    if (w <= 0 || h <= 0) return;
    final sx = w / width, sy = h / height;
    for (final i in items) {
      i.x *= sx;
      i.y *= sy;
      i.vy *= sy;
    }
    basketX *= sx;
    width = w;
    height = h;
    setBasketX(basketX);
  }

  void resumeAfterAlert() => awaitingAlert = false;

  // ---------------------------------------------------------------- bucle

  /// Avanza [dt] segundos con sub-pasos fijos (evita atravesar la cesta).
  void update(double dt) {
    var rem = dt.clamp(0.0, 0.5).toDouble();
    while (rem > 1e-9 && !finished && !awaitingAlert) {
      final s = math.min(rem, 1 / 60);
      _step(s);
      rem -= s;
    }
    _ageEffects(dt.clamp(0.0, 0.1).toDouble());
  }

  void _step(double dt) {
    elapsed += dt;
    if (!alertShown && elapsed >= cfg.phase2End) {
      elapsed = cfg.phase2End;
      alertShown = true;
      awaitingAlert = true;
      onAlert?.call();
      return;
    }
    if (elapsed >= cfg.duration) {
      elapsed = cfg.duration;
      finished = true;
      onFinish?.call();
      return;
    }
    _spawnTimer -= dt;
    if (_spawnTimer <= 0) {
      _spawn();
      _spawnTimer = _nextInterval();
    }
    for (final it in items) {
      if (it.caught) continue;
      final prev = it.y;
      it.y += it.vy * dt;
      it.age += dt;
      _collide(it, prev);
    }
    items.removeWhere((i) => i.caught || i.y - itemSize > height);
  }

  void _ageEffects(double dt) {
    for (final p in popups) {
      p.age += dt;
      p.y -= dt * itemSize * 1.4;
    }
    popups.removeWhere((p) => p.age > 0.9);
    for (final p in particles) {
      p.life -= dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += 600 * dt;
    }
    particles.removeWhere((p) => p.life <= 0);
  }

  // ---------------------------------------------------------------- aparición

  double _nextInterval() {
    final p = phase;
    if (p == 1) return _between(cfg.p1IntervalMin, cfg.p1IntervalMax);
    if (p == 2) {
      final u = _u();
      return _lerp(cfg.p2IntervalStart, cfg.p2IntervalEnd, u) *
          _between(0.95, 1.1);
    }
    return _between(cfg.p3IntervalMin, cfg.p3IntervalMax);
  }

  double _u() => ((elapsed - cfg.phase1End) / (cfg.phase2End - cfg.phase1End))
      .clamp(0.0, 1.0)
      .toDouble();

  double _between(double a, double b) => a + _rnd.nextDouble() * (b - a);
  double _lerp(double a, double b, double t) => a + (b - a) * t;

  /// Probabilidad de obstáculo, tiempo de caída y probabilidad de estrella.
  (double, double, double) _params() {
    double pPos, fall, star;
    switch (phase) {
      case 1:
        pPos = cfg.p1Positive;
        fall = _between(cfg.p1FallMin, cfg.p1FallMax);
        star = cfg.starChance1;
      case 2:
        pPos = cfg.p2Positive;
        fall = _lerp(cfg.p2FallStart, cfg.p2FallEnd, _u());
        star = cfg.starChance2;
      default:
        pPos = cfg.p3Positive;
        fall = cfg.p3Fall;
        star = cfg.starChance3;
    }
    final pObs = (1 - pPos) * difficulty.obstacleScale;
    return (
      pObs,
      fall / (difficulty.speedScale * cfg.fallSpeed),
      (star * difficulty.starScale).clamp(0.0, 0.5).toDouble(),
    );
  }

  FallingItem _spawn() {
    final (pObs, fall, pStar) = _params();
    var obstacle = _rnd.nextDouble() < pObs;
    final maxRun = phase == 3 ? 7 : 2;
    if (obstacle && consecutiveObstacles >= maxRun) {
      obstacle = false;
    }
    ItemKind kind;
    if (obstacle) {
      consecutiveObstacles++;
      final showerP = phase == 3 ? 0.9 : 0.4;
      kind = _rnd.nextDouble() < showerP ? ItemKind.shower : ItemKind.soap;
    } else {
      consecutiveObstacles = 0;
      if (_rnd.nextDouble() < pStar) {
        kind = ItemKind.star;
      } else {
        final r = _rnd.nextDouble();
        kind = r < 0.45
            ? ItemKind.nutella
            : (r < 0.72 ? ItemKind.mic : ItemKind.gamepad);
      }
    }
    final half = itemSize / 2;
    final x = half + 6 + _rnd.nextDouble() * math.max(1, width - itemSize - 12);
    return spawnItem(kind, x, fall: fall);
  }

  /// Crea un objeto concreto (también usado por las pruebas).
  FallingItem spawnItem(ItemKind kind, double x, {double fall = 3, double? y}) {
    final it = FallingItem(
      _nextId++,
      kind,
      x,
      y ?? -itemSize,
      (height + itemSize * 2) / fall,
    );
    items.add(it);
    return it;
  }

  // ---------------------------------------------------------------- colisión

  void _collide(FallingItem it, double prevY) {
    final r = itemSize / 2;
    // Hitbox favorable para lo positivo y algo más pequeña para los obstáculos.
    final hr = it.kind.positive ? r * 1.1 : r * 0.7;
    final top = basketTop;
    final depth = basketH * 0.45;
    final prevBottom = prevY + hr;
    final curBottom = it.y + hr;
    if (curBottom < top || prevBottom > top + depth) return;
    if ((it.x - basketX).abs() > basketW / 2 + hr * 0.5) return;
    _catch(it);
  }

  void _catch(FallingItem it) {
    it.caught = true;
    final delta = it.kind.points;
    score = math.max(0, score + delta);
    popups.add(
      FloatText(
        delta > 0 ? '+$delta' : '$delta',
        it.x,
        basketTop - itemSize * 0.3,
        delta > 0,
      ),
    );
    if (particles.length < 80) {
      for (var i = 0; i < 8; i++) {
        final a = -math.pi * (0.1 + 0.8 * _rnd.nextDouble());
        final sp = 120 + _rnd.nextDouble() * 260;
        particles.add(
          Particle(
            it.x,
            basketTop,
            math.cos(a) * sp,
            math.sin(a) * sp,
            delta > 0 ? i % 3 : 3 + i % 2,
          ),
        );
      }
    }
    if (it.kind == ItemKind.nutella) {
      nutellaStreak++;
      if (nutellaStreak >= 3) {
        nutellaStreak = 0;
        onNutellaStreak?.call();
      }
    } else {
      nutellaStreak = 0;
    }
    onCatch?.call(it.kind, delta);
  }
}
