import 'dart:math' as math;

/// Valores de sensibilidad del detector de mamá, centralizados.
/// (El panel debug puede modificarlos; en release se quedan como están.)
class MicConfig {
  MicConfig._();

  /// Duración de la calibración del ruido ambiental.
  static int calibrationMs = 1000;

  /// Cuántos dB por encima del ruido ambiental cuenta como «voz normal».
  static double voiceAboveNoiseDb = 11;

  /// Cuántos dB por encima del ruido se considera «algo se oye» (voz baja).
  static double lowAboveNoiseDb = 5;

  /// Nivel absoluto mínimo (dBFS) para aceptar voz, aunque el ruido sea muy bajo.
  static double minVoiceDb = -60;

  /// Tiempo acumulado de voz sostenida necesario.
  static int sustainMs = 1500;

  /// Huecos cortos (respiración, pausas entre sílabas) que no reinician.
  static int gapToleranceMs = 280;

  /// Silencio total tras el que se muestra «¿Hola?».
  static int silenceHintMs = 4000;

  /// Tras este tiempo sin éxito se ofrece el botón alternativo.
  static int fallbackMs = 12000;

  /// Suavizado exponencial (0..1; más alto = más reactivo).
  static double smoothing = 0.35;

  /// Separación mínima entre mensajes de ayuda.
  static int hintGapMs = 6000;
}

enum VoiceEvent { none, silenceHint, lowVolume, success }

class VoiceReading {
  const VoiceReading(
    this.level,
    this.calibrated,
    this.event, {
    this.noiseDb,
    this.progress = 0,
  });

  /// Intensidad 0..1 para dibujar el medidor (nada técnico).
  final double level;
  final bool calibrated;

  /// Avance hacia la detección (0..1) para llenar la barra.
  final double progress;
  final VoiceEvent event;
  final double? noiseDb;
}

/// Lógica pura (sin micrófono ni reloj propios) que decide si se oyó una
/// llamada «a volumen normal». Solo mira la intensidad: no interpreta palabras.
class VoiceDetector {
  int? _startMs;
  int _lastMs = 0;
  double _calSum = 0;
  int _calN = 0;
  double _noise = -60;
  double _smooth = -90;
  bool _calibrated = false;
  int _voiceMs = 0;
  int _lastLoudMs = 0;
  int _lowMs = 0;
  int _lastActivityMs = 0;
  int _lastHintMs = -1 << 30;
  int _hints = 0;
  bool _succeeded = false;

  bool get calibrated => _calibrated;
  double get noiseDb => _noise;
  double get smoothDb => _smooth;
  int get voiceMs => _voiceMs;

  void reset() {
    _startMs = null;
    _calSum = 0;
    _calN = 0;
    _calibrated = false;
    _voiceMs = 0;
    _lowMs = 0;
    _hints = 0;
    _succeeded = false;
    _lastHintMs = -1 << 30;
  }

  /// [db] en dBFS (≈ -90 silencio … 0 máximo) y [nowMs] reloj monotónico.
  VoiceReading update(double db, int nowMs) {
    final c = MicConfig.smoothing;
    _startMs ??= nowMs;
    final dt = math.max(0, nowMs - _lastMs);
    _lastMs = nowMs;
    final value = db.isFinite ? db.clamp(-100.0, 0.0).toDouble() : -100.0;
    _smooth = _smooth <= -89 ? value : _smooth + (value - _smooth) * c;

    if (!_calibrated) {
      _calSum += value;
      _calN++;
      if (nowMs - _startMs! >= MicConfig.calibrationMs && _calN >= 3) {
        _noise = _calSum / _calN;
        _calibrated = true;
        _lastActivityMs = nowMs;
      }
      return VoiceReading(0, false, VoiceEvent.none, noiseDb: _noise);
    }

    final above = _smooth - _noise;
    final audible = _smooth >= MicConfig.minVoiceDb;
    final isVoice = audible && above >= MicConfig.voiceAboveNoiseDb;
    final isLow = audible && above >= MicConfig.lowAboveNoiseDb;
    final level = audible
        ? (above / (MicConfig.voiceAboveNoiseDb * 1.1)).clamp(0.0, 1.0)
        : 0.0;

    var event = VoiceEvent.none;
    if (isLow) _lastActivityMs = nowMs;

    if (isVoice) {
      _lastLoudMs = nowMs;
      _voiceMs += dt;
      _lowMs = 0;
    } else if (nowMs - _lastLoudMs > MicConfig.gapToleranceMs) {
      _voiceMs = 0;
      if (isLow) _lowMs += dt;
    }

    if (!_succeeded && _voiceMs >= MicConfig.sustainMs) {
      _succeeded = true;
      event = VoiceEvent.success;
    } else if (!_succeeded && nowMs - _lastHintMs >= MicConfig.hintGapMs) {
      if (nowMs - _lastActivityMs >= MicConfig.silenceHintMs) {
        event = VoiceEvent.silenceHint;
        _lastHintMs = nowMs;
        _lastActivityMs = nowMs;
      } else if (_lowMs >= 450 && _hints < 3) {
        event = VoiceEvent.lowVolume;
        _lastHintMs = nowMs;
        _hints++;
        _lowMs = 0;
      }
    }
    return VoiceReading(
      _succeeded ? 1 : level,
      true,
      event,
      noiseDb: _noise,
      progress: _succeeded
          ? 1
          : (_voiceMs / MicConfig.sustainMs).clamp(0.0, 1.0),
    );
  }
}
