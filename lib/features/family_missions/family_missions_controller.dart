import 'package:flutter/foundation.dart';

import 'config/family_missions_config.dart';
import 'models/family_mission.dart';
import 'models/mission_status.dart';

/// Progreso de las seis misiones (solo en memoria).
/// Garantiza orden secuencial: solo la siguiente misión se desbloquea.
class FamilyMissionsController extends ChangeNotifier {
  FamilyMissionsController() {
    reset(notify: false);
  }

  late List<MissionState> _states;

  /// Última misión desbloqueada (para animar el regalo recién abierto).
  int? lastUnlocked;

  List<MissionState> get states => List.unmodifiable(_states);
  MissionStatus statusOf(int i) => _states[i].status;

  int get completedCount =>
      _states.where((s) => s.status == MissionStatus.completed).length;
  bool get allCompleted => completedCount == _states.length;

  /// Misión disponible o en curso (como máximo una).
  int? get activeIndex {
    for (var i = 0; i < _states.length; i++) {
      final s = _states[i].status;
      if (s == MissionStatus.available ||
          s == MissionStatus.inProgress ||
          s == MissionStatus.pendingConfirmation) {
        return i;
      }
    }
    return null;
  }

  void reset({bool notify = true}) {
    _states = [
      for (final m in familyMissions)
        MissionState(
          m,
          m.position == 0 ? MissionStatus.available : MissionStatus.locked,
        ),
    ];
    lastUnlocked = null;
    if (notify) notifyListeners();
  }

  /// Abre una misión: solo si está disponible (o ya en curso).
  bool open(int i) {
    final s = _states[i].status;
    if (s != MissionStatus.available &&
        s != MissionStatus.inProgress &&
        s != MissionStatus.pendingConfirmation) {
      return false;
    }
    _states[i].status = MissionStatus.inProgress;
    notifyListeners();
    return true;
  }

  void markPending(int i) {
    if (_states[i].status == MissionStatus.inProgress) {
      _states[i].status = MissionStatus.pendingConfirmation;
      notifyListeners();
    }
  }

  /// Completa la misión (una sola vez) y desbloquea únicamente la siguiente.
  bool complete(int i) {
    if (_states[i].status == MissionStatus.completed) return false;
    if (_states[i].status == MissionStatus.locked) return false;
    _states[i].status = MissionStatus.completed;
    if (i + 1 < _states.length &&
        _states[i + 1].status == MissionStatus.locked) {
      _states[i + 1].status = MissionStatus.available;
      lastUnlocked = i + 1;
    } else {
      lastUnlocked = null;
    }
    notifyListeners();
    return true;
  }

  // ---- solo depuración ----

  void debugComplete(int i) {
    for (var k = 0; k <= i; k++) {
      _states[k].status = MissionStatus.completed;
    }
    if (i + 1 < _states.length) {
      _states[i + 1].status = MissionStatus.available;
      for (var k = i + 2; k < _states.length; k++) {
        _states[k].status = MissionStatus.locked;
      }
    }
    lastUnlocked = null;
    notifyListeners();
  }

  void debugCompleteAll() => debugComplete(_states.length - 1);

  /// Deja disponibles las anteriores completadas y la [i] disponible.
  void debugMakeAvailable(int i) {
    for (var k = 0; k < _states.length; k++) {
      _states[k].status = k < i
          ? MissionStatus.completed
          : (k == i ? MissionStatus.available : MissionStatus.locked);
    }
    lastUnlocked = null;
    notifyListeners();
  }
}
