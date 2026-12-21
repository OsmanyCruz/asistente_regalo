import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../features/debug/dev_hooks.dart';

enum MicStatus { ready, denied, unavailable }

/// Micrófono SIMULADO: la app NO usa el micrófono real (sin permisos, sin
/// cortar la música). El detector se comporta como si escuchara y reacciona
/// solo, con un nivel de «voz» que sube tras unos segundos.
abstract class MicService {
  /// Nivel instantáneo en dBFS (≈ -90 silencio … 0 máximo).
  Stream<double> get levels;

  /// Pide permiso (si hace falta) y empieza a medir.
  Future<MicStatus> start();

  /// Detiene la captura y libera el micrófono. Se puede llamar varias veces.
  Future<void> stop();

  /// Fábrica sustituible en pruebas. Por defecto, siempre simulado.
  static MicService Function() create = () {
    if (kDebugMode && DevHooks.micMode.value != null) {
      return FakeMicService(DevHooks.micMode.value!);
    }
    return FakeMicService('voice', voiceAtMs: 8000);
  };
}

/// Micrófono simulado (pruebas y panel debug).
/// [mode]: ready/voice, silence, low, denied, unavailable.
class FakeMicService implements MicService {
  FakeMicService(this.mode, {this.noiseDb = -62, this.voiceAtMs = 2200});
  final int voiceAtMs;
  final String mode;
  final double noiseDb;
  bool stopped = false;
  Timer? _t;
  final StreamController<double> _ctrl = StreamController<double>.broadcast();
  int _n = 0;

  @override
  Stream<double> get levels => _ctrl.stream;

  @override
  Future<MicStatus> start() async {
    if (mode == 'denied') return MicStatus.denied;
    if (mode == 'unavailable') return MicStatus.unavailable;
    _t = Timer.periodic(const Duration(milliseconds: 80), (_) {
      _n++;
      if (_ctrl.isClosed) return;
      final t = _n * 80;
      double v = noiseDb + (_n.isEven ? 1.2 : -1.2);
      if (t > 1500) {
        if (mode == 'low') v = noiseDb + 8;
        if (mode == 'voice' || mode == 'ready') {
          if (t > voiceAtMs) v = noiseDb + 24 + 5 * ((_n % 5) / 4.0);
        }
      }
      _ctrl.add(v);
    });
    return MicStatus.ready;
  }

  @override
  Future<void> stop() async {
    stopped = true;
    _t?.cancel();
    if (!_ctrl.isClosed) await _ctrl.close();
  }
}
