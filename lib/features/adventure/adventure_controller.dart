import 'package:flutter/foundation.dart';

import '../../core/constants/app_config.dart';

enum AdventureStage {
  giftSelection,
  familyCaptcha,
  fingerprintScanner,
  momQuestion,
  showerQuestion,
  impossibleDecision,
  detectorReport,
  gameIntroduction,
  gamePlaying,
  gameResult,
  giftLocation,
  santaClues,
  emotionalMessage,
  christmasEnding,
}

/// Progreso de la aventura. Evita avanzar dos veces por un doble toque.
class AdventureController extends ChangeNotifier {
  AdventureController({AdventureStage start = AdventureStage.giftSelection})
    : _stage = start;

  AdventureStage _stage;
  int gameLosses = 0;
  Difficulty difficulty = Difficulty.normal;

  /// Cambia cada vez que se reinicia la experiencia (fuerza nuevas escenas).
  int session = 0;

  AdventureStage get stage => _stage;

  /// Dificultad en función de las derrotas: tras 2 se facilita sin avisar.
  Difficulty get currentDifficulty {
    if (difficulty == Difficulty.veryEasy) return Difficulty.veryEasy;
    return gameLosses >= 2 ? Difficulty.easy : Difficulty.normal;
  }

  /// Avanza a la siguiente etapa solo si seguimos en [from].
  bool advance(AdventureStage from) {
    if (_stage != from) return false;
    final i = from.index + 1;
    if (i >= AdventureStage.values.length) return false;
    _stage = AdventureStage.values[i];
    notifyListeners();
    return true;
  }

  /// Marca progreso interno de una escena compuesta (juego / final).
  void markStage(AdventureStage s) {
    if (_stage == s) return;
    _stage = s;
    notifyListeners();
  }

  void registerLoss() => gameLosses++;

  void goTo(AdventureStage s) {
    _stage = s;
    notifyListeners();
  }

  /// Recrea la escena actual (reinicia la dinámica en curso).
  void reloadScene() {
    session++;
    notifyListeners();
  }

  void restart() {
    _stage = AdventureStage.giftSelection;
    gameLosses = 0;
    difficulty = Difficulty.normal;
    session++;
    notifyListeners();
  }
}

/// Clave de escena: etapas que comparten pantalla.
String sceneKeyFor(AdventureStage s) => switch (s) {
  AdventureStage.gameIntroduction ||
  AdventureStage.gamePlaying ||
  AdventureStage.gameResult => 'game',
  AdventureStage.giftLocation ||
  AdventureStage.santaClues ||
  AdventureStage.emotionalMessage ||
  AdventureStage.christmasEnding => 'finale',
  _ => s.name,
};
