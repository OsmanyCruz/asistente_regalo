import '../family_missions/family_missions_controller.dart';

import 'package:flutter/foundation.dart';

/// Comandos de depuración que el panel debug envía a las escenas.
/// Inertes en release (nadie los escribe).
class DevHooks {
  DevHooks._();

  /// 'win' | 'lose' | null
  static final ValueNotifier<String?> gameResult = ValueNotifier(null);

  /// Micrófono simulado: null (real) | voice | silence | low | denied | unavailable
  static final ValueNotifier<String?> micMode = ValueNotifier(null);

  /// Fase a la que debe saltar el detector de mamá al abrirse (nombre de fase).
  static String? momPhase;

  /// Fase inicial de la transición al videojuego (suspicion | idea | hint | games | dare).
  static String? challengePhase;

  /// Salto del juego al abrirse: win | twist.
  static String? gamePhase;

  /// Fase inicial de la verificación de identidad (intro | scan).
  static String? identityPhase;

  /// Cada incremento completa el escáner de huella que esté en pantalla.
  static final ValueNotifier<int> completeScan = ValueNotifier(0);

  /// Lecturas en vivo del micrófono (solo se muestran en debug).
  static final ValueNotifier<String> micInfo = ValueNotifier('');

  /// Escena inicial del desenlace en debug (nombre de fase).
  static String? locationPhase;

  /// Controlador de misiones activo (solo debug), para los atajos.
  static FamilyMissionsController? missions;

  /// Misiones: ruta de arranque (map, m1…m6, m6reveal, m6analysis,
  /// m6hair, all).
  static String? missionStart;

  /// Cada incremento adelanta el temporizador activo (abrazo / baile).
  static final ValueNotifier<int> skipTimer = ValueNotifier(0);

  /// Cada incremento gana la ronda de cachipún en curso.
  static final ValueNotifier<int> rpsWin = ValueNotifier(0);
}
