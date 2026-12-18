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
}
