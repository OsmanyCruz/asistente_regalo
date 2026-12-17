import 'package:flutter/foundation.dart';

/// Comandos de depuración que el panel debug envía a las escenas.
/// Inertes en release (nadie los escribe).
class DevHooks {
  DevHooks._();

  /// 'win' | 'lose' | null
  static final ValueNotifier<String?> gameResult = ValueNotifier(null);
}
