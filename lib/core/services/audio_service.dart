import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../constants/app_assets.dart';
import '../constants/app_config.dart';

/// Controlador de audio centralizado. Nunca lanza errores si falta un recurso.
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  /// En tests se desactiva.
  bool enabled = true;
  final ValueNotifier<bool> muted = ValueNotifier(false);
  double musicVolume = 0.25;
  double sfxVolume = 0.6;

  AudioPlayer? _music;
  Music? _current;

  /// Pista que debería estar sonando (aunque haya fallado al arrancar).
  Music? _wanted;
  double _duck = 1;
  double _fade = 1;
  int _gen = 0;
  int _duckGen = 0;
  bool _paused = false;

  final List<AudioPlayer> _pool = [];
  int _poolIdx = 0;
  AudioPlayer? _loop;

  bool get _off => !enabled || DevConfig.simulateMissingAssets;
  double get _musicLevel =>
      muted.value ? 0 : (musicVolume * _duck * _fade).clamp(0, 1).toDouble();

  Music? get currentMusic => _current;

  /// Los navegadores bloquean el audio hasta el primer gesto del usuario:
  /// al recibirlo se reintenta la música actual.
  Future<void> onUserGesture() async {
    unawaited(ensurePlaying());
    final m = _wanted;
    if (m == null) return;
    // Si la música ya suena NO se reinicia (sigue donde iba); ensurePlaying
    // la reanuda si el navegador la había dejado en pausa. Solo se vuelve a
    // lanzar si falló y se quedó sin reproductor.
    if (_music == null || _current == null) {
      _current = null;
      await playMusic(m);
    }
  }

  /// Operaciones de música en curso (arranque / parada).
  int _ops = 0;
  Timer? _watchdog;

  /// Vigilante: si la música debería sonar y se quedó parada, sin reproductor
  /// o con el volumen atascado en 0, la repara sin esperar a un cambio de escena.
  void startWatchdog() {
    _watchdog ??= Timer.periodic(const Duration(milliseconds: 1500), (_) {
      if (_off || _paused || _preloaded || _ops > 0) return;
      final m = _wanted;
      if (m == null) return;
      if (_music == null || _current == null) {
        _current = null;
        unawaited(playMusic(m));
        return;
      }
      if (_fade < 1) {
        _fade = 1;
        _applyMusicVolume();
      }
      unawaited(ensurePlaying());
    });
  }

  bool _contextSet = false;

  /// Mezcla con otros sonidos y no pelea por el foco de audio: así el
  /// micrófono o los efectos no dejan la música en pausa para siempre.
  Future<void> _configureContext() async {
    if (_contextSet) return;
    _contextSet = true;
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
            .build(),
      );
    } catch (_) {}
  }

  /// Si la música debería sonar pero el reproductor está parado, la reanuda.
  Future<void> ensurePlaying() async {
    final p = _music;
    if (_off || _paused || _preloaded || p == null) return;
    try {
      if (p.state != PlayerState.playing) await p.resume();
    } catch (_) {}
  }

  void toggleMute() {
    muted.value = !muted.value;
    _applyMusicVolume();
    if (muted.value) {
      _loop?.setVolume(0).catchError((_) {});
    }
  }

  void _applyMusicVolume() {
    _music?.setVolume(_musicLevel).catchError((_) {});
  }

  /// Cambia de música con transición suave. Nunca suenan dos a la vez.
  Future<void> playMusic(Music m, {int startAtSec = 0}) async {
    // Si la misma pista ya está activa no se reinicia; pero si quedó "activa"
    // sin reproductor (fallo anterior) se vuelve a intentar.
    if (_off) return;
    _wanted = m;
    startWatchdog();
    if (_current == m && _music != null) {
      unawaited(ensurePlaying());
      return;
    }
    unawaited(_configureContext());
    _current = m;
    final gen = ++_gen;
    _ops++;
    try {
      // Un único reproductor persistente: los navegadores móviles (Safari/iOS)
      // solo dejan sonar el elemento de audio que se "desbloqueó" con un toque,
      // así que se reutiliza en vez de crear uno nuevo en cada escena.
      var p = _music;
      if (p != null) {
        await _ramp(0, 350, gen);
        if (gen != _gen) return;
        await p.stop().catchError((_) {});
      } else {
        p = AudioPlayer();
        _music = p;
        await p.setReleaseMode(ReleaseMode.loop);
      }
      if (gen != _gen) return;
      _fade = 0;
      await p.setVolume(0);
      await p.play(AssetSource(m.source), volume: 0);
      if (startAtSec > 0) {
        await p.seek(Duration(seconds: startAtSec)).catchError((_) {});
      }
      if (_paused) await p.pause();
      await _ramp(1, 700, gen);
    } catch (_) {
      // Recurso ausente o plataforma sin audio: la experiencia continúa.
      // Se libera el estado para que el siguiente cambio de escena reintente.
      if (gen == _gen) {
        _current = null;
        final broken = _music;
        _music = null;
        unawaited(broken?.dispose().catchError((_) {}));
      }
    } finally {
      _ops--;
    }
  }

  bool _preloaded = false;
  Future<void>? _preloading;

  /// Prepara una pista en pausa (cargada y colocada en [startAtSec]) para
  /// que [startPreloaded] la haga sonar al instante.
  Future<void> preloadMusic(Music m, {int startAtSec = 0}) {
    final f = _preload(m, startAtSec);
    _preloading = f;
    return f;
  }

  Future<void> _preload(Music m, int startAtSec) async {
    if (_off) return;
    _wanted = m;
    _current = m;
    final gen = ++_gen;
    _ops++;
    try {
      var p = _music;
      if (p != null) {
        await _ramp(0, 250, gen);
        if (gen != _gen) return;
        await p.stop().catchError((_) {});
      } else {
        p = AudioPlayer();
        _music = p;
        await p.setReleaseMode(ReleaseMode.loop);
      }
      if (gen != _gen) return;
      _fade = 0;
      _preloaded = true;
      await p.setVolume(0);
      await p.setSource(AssetSource(m.source));
      if (startAtSec > 0) await p.seek(Duration(seconds: startAtSec));
    } catch (_) {
      _preloaded = false;
      if (gen == _gen) _current = null;
    } finally {
      _ops--;
    }
  }

  /// Hace sonar de inmediato la pista preparada con [preloadMusic].
  Future<void> startPreloaded() async {
    if (_off) return;
    try {
      await _preloading;
      final p = _music;
      if (!_preloaded || p == null) return;
      _preloaded = false;
      _fade = 1;
      await p.setVolume(_musicLevel);
      await p.resume();
    } catch (_) {
      _preloaded = false;
    }
  }

  /// Elige la pista de baile: tu canción (kpop_dance.mp3) si existe y, si no,
  /// la salsa original incluida. Nunca falla.
  Future<Music> resolveDanceTrack() async {
    try {
      await rootBundle.load('assets/${Music.kpop.source}');
      return Music.kpop;
    } catch (_) {
      return Music.salsa;
    }
  }

  Future<void> stopMusic({int fadeMs = 500}) async {
    if (_off) return;
    final gen = ++_gen;
    _current = null;
    _wanted = null;
    final old = _music;
    if (old == null) return;
    _ops++;
    try {
      await _ramp(0, fadeMs, gen);
      if (gen != _gen) return;
      await old.stop();
    } catch (_) {
    } finally {
      _ops--;
    }
  }

  Future<void> _ramp(double to, int ms, int gen) async {
    final from = _fade;
    final steps = (ms / 40).ceil().clamp(1, 100);
    for (var i = 1; i <= steps; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 40));
      if (gen != _gen) return;
      _fade = from + (to - from) * i / steps;
      _applyMusicVolume();
    }
  }

  /// Baja o sube el volumen de la música actual (1 = normal).
  Future<void> duck(double factor) async {
    if (_off) return;
    final gen = ++_duckGen;
    final from = _duck;
    for (var i = 1; i <= 10; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 40));
      if (gen != _duckGen) return;
      _duck = from + (factor - from) * i / 10;
      _applyMusicVolume();
    }
  }

  /// Silencia los efectos (p. ej. mientras el detector escucha el micrófono).
  bool sfxBlocked = false;

  Future<void>? _warm;

  /// Crea (una sola vez) los reproductores de efectos y deja en caché todos
  /// los sonidos, para que el primer efecto no provoque un tirón: antes el
  /// primer descuento del juego creaba reproductores y cargaba el archivo en
  /// pleno juego.
  Future<void> warmUp() => _warm ??= _doWarmUp();

  Future<void> _doWarmUp() async {
    if (_off) return;
    try {
      for (var i = 0; i < 12; i++) {
        final p = AudioPlayer();
        await p.setPlayerMode(PlayerMode.lowLatency);
        _pool.add(p);
      }
      await AudioCache.instance.loadAll([for (final s in Sfx.values) s.source]);
    } catch (_) {}
  }

  Future<void> sfx(Sfx s, {double volume = 1}) async {
    if (_off || muted.value || sfxBlocked) return;
    try {
      await warmUp();
      // Un reproductor libre: así un sonido largo (éxito, victoria) no lo
      // corta otro efecto que llegue justo después.
      final p = _pool.firstWhere(
        (x) => x.state != PlayerState.playing,
        orElse: () => _pool[_poolIdx++ % _pool.length],
      );
      if (p.state == PlayerState.playing) await p.stop();
      await p.play(
        AssetSource(s.source),
        volume: (sfxVolume * volume).clamp(0, 1).toDouble(),
      );
    } catch (_) {}
  }

  Future<void> startLoop(Sfx s, {double volume = 0.8}) async {
    if (_off || muted.value || sfxBlocked) return;
    try {
      await stopLoop();
      final p = AudioPlayer();
      _loop = p;
      await p.setReleaseMode(ReleaseMode.loop);
      await p.play(
        AssetSource(s.source),
        volume: (sfxVolume * volume).clamp(0, 1).toDouble(),
      );
    } catch (_) {}
  }

  Future<void> stopLoop() async {
    final p = _loop;
    _loop = null;
    if (p == null) return;
    try {
      await p.stop();
      await p.dispose();
    } catch (_) {}
  }

  Future<void> pauseAll() async {
    _paused = true;
    if (_off) return;
    try {
      await _music?.pause();
      await _loop?.pause();
    } catch (_) {}
  }

  Future<void> resumeAll() async {
    _paused = false;
    if (_off) return;
    try {
      await _music?.resume();
      await _loop?.resume();
    } catch (_) {}
  }
}
