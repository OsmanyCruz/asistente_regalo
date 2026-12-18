import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

import '../../features/debug/dev_hooks.dart';

enum MicStatus { ready, denied, unavailable }

/// Acceso al micrófono SOLO para medir la intensidad del sonido.
/// No guarda audio, no reconoce voz y no envía nada a ningún sitio.
abstract class MicService {
  /// Nivel instantáneo en dBFS (≈ -90 silencio … 0 máximo).
  Stream<double> get levels;

  /// Pide permiso (si hace falta) y empieza a medir.
  Future<MicStatus> start();

  /// Detiene la captura y libera el micrófono. Se puede llamar varias veces.
  Future<void> stop();

  /// Fábrica sustituible en pruebas.
  static MicService Function() create = () {
    if (kDebugMode && DevHooks.micMode.value != null) {
      return FakeMicService(DevHooks.micMode.value!);
    }
    return RecordMicService();
  };
}

class RecordMicService implements MicService {
  AudioRecorder? _rec;
  StreamSubscription<Uint8List>? _pcm;
  Timer? _poll;
  final StreamController<double> _ctrl = StreamController<double>.broadcast();
  bool _stopped = false;

  @override
  Stream<double> get levels => _ctrl.stream;

  @override
  Future<MicStatus> start() async {
    try {
      final rec = AudioRecorder();
      _rec = rec;
      if (!await rec.hasPermission()) {
        await stop();
        return MicStatus.denied;
      }
      // Flujo en memoria que se descarta: nunca se escribe ningún archivo.
      final stream = await rec.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
          autoGain: false,
          echoCancel: true,
          noiseSuppress: false,
        ),
      );
      _pcm = stream.listen((_) {}, onError: (_) {});
      _poll = Timer.periodic(const Duration(milliseconds: 80), (_) async {
        if (_stopped) return;
        try {
          final a = await rec.getAmplitude();
          if (!_stopped && !_ctrl.isClosed) _ctrl.add(a.current);
        } catch (_) {}
      });
      return MicStatus.ready;
    } catch (_) {
      await stop();
      return MicStatus.unavailable;
    }
  }

  @override
  Future<void> stop() async {
    if (_stopped) return;
    _stopped = true;
    _poll?.cancel();
    await _pcm?.cancel();
    final rec = _rec;
    _rec = null;
    try {
      await rec?.stop();
    } catch (_) {}
    try {
      await rec?.dispose();
    } catch (_) {}
    if (!_ctrl.isClosed) await _ctrl.close();
  }
}

/// Micrófono simulado (pruebas y panel debug).
/// [mode]: ready/voice, silence, low, denied, unavailable.
class FakeMicService implements MicService {
  FakeMicService(this.mode, {this.noiseDb = -62});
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
      double v = noiseDb;
      if (t > 1500) {
        if (mode == 'low') v = noiseDb + 8;
        if (mode == 'voice' || mode == 'ready') {
          if (t > 2200) v = noiseDb + 26;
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
