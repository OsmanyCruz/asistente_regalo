/// Parámetros de producción y ajustes de desarrollo.
///
/// Los valores por defecto NO se tocan para pruebas; el panel de debug
/// (solo en modo debug) modifica [DevConfig] y [GameConfig.live] en memoria.
class DevConfig {
  DevConfig._();

  /// Multiplicador de velocidad de animaciones/esperas (1 = normal).
  static double animSpeed = 1;

  /// Multiplicador de velocidad de escritura de los diálogos.
  static double dialogueSpeed = 1;

  /// Simula que faltan fotos/audios.
  static bool simulateMissingAssets = false;

  static int ms(int base) => (base / animSpeed).round().clamp(1, 600000);

  static Duration dur(int baseMs) => Duration(milliseconds: ms(baseMs));
}

class AppConfig {
  AppConfig._();

  /// Intentos en los que el botón "A mí" escapa antes de dejarse pulsar.
  static int runawayEscapes = 5;

  static const int captchaHintAfter = 3;
  static const int captchaAssistAfter = 5;

  static const int scannerSeconds = 5;
  static const int showerLieSkipAfter = 2;
}

enum Difficulty { normal, easy, veryEasy }

/// Parámetros del minijuego "Atrapa la Nutella".
class GameConfig {
  GameConfig();

  /// Configuración activa (el panel debug puede modificarla).
  static GameConfig live = GameConfig();

  double duration = 45;
  int target = 150;
  double alertRemaining = 10;
  double phase1End = 15;

  /// Multiplicador global de velocidad de caída.
  double fallSpeed = 1;

  // Fase 1
  double p1IntervalMin = 0.75, p1IntervalMax = 0.95;
  double p1FallMin = 3.0, p1FallMax = 4.0;
  double p1Positive = 0.85;

  // Fase 2 (de 0.75→0.5 s y de 3→2 s de caída)
  double p2IntervalStart = 0.75, p2IntervalEnd = 0.5;
  double p2FallStart = 3.0, p2FallEnd = 2.0;
  double p2Positive = 0.70;

  // Fase 3 (lluvia de duchas)
  double p3IntervalMin = 0.5, p3IntervalMax = 0.6;
  double p3Fall = 1.9;
  double p3Positive = 0.60;

  double basketFraction = 0.18;
  double starChance1 = 0.04, starChance2 = 0.07, starChance3 = 0.15;

  double get phase2End => duration - alertRemaining;
}

/// Estado global de pausa (app en segundo plano).
class AppPause {
  AppPause._();
  static bool paused = false;
}
