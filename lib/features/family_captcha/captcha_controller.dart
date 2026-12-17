import 'package:flutter/foundation.dart';

import '../../core/constants/app_config.dart';
import 'family_photos_config.dart';

enum CaptchaResult { empty, correct, onlyAgustina, onlyMama, all, incomplete }

/// Lógica del CAPTCHA basada en metadatos (no en la posición de la imagen).
class CaptchaController extends ChangeNotifier {
  CaptchaController({List<FamilyPhoto>? photos})
    : photos = photos ?? familyPhotos;

  final List<FamilyPhoto> photos;
  final Set<String> selected = {};
  int failedAttempts = 0;

  Set<String> get correctIds => {
    for (final p in photos)
      if (p.people.contains(Person.osmany)) p.id,
  };

  bool get hintVisible => failedAttempts >= AppConfig.captchaHintAfter;
  bool get assistActive => failedAttempts >= AppConfig.captchaAssistAfter;

  /// Fotos de Osmany todavía sin marcar (para el resaltado de ayuda).
  Set<String> get missingCorrect => correctIds.difference(selected);

  void toggle(String id) {
    selected.contains(id) ? selected.remove(id) : selected.add(id);
    notifyListeners();
  }

  CaptchaResult peek() {
    if (selected.isEmpty) return CaptchaResult.empty;
    final sel = photos.where((p) => selected.contains(p.id)).toList();
    if (sel.length == photos.length) return CaptchaResult.all;
    if (selected.length == correctIds.length &&
        selected.containsAll(correctIds)) {
      return CaptchaResult.correct;
    }
    if (sel.every((p) => !p.people.contains(Person.osmany))) {
      if (sel.every((p) => p.people.contains(Person.agustina))) {
        return CaptchaResult.onlyAgustina;
      }
      if (sel.every((p) => p.people.contains(Person.mama))) {
        return CaptchaResult.onlyMama;
      }
    }
    return CaptchaResult.incomplete;
  }

  /// Verifica la selección. Vacía no cuenta como intento; el resto de fallos sí.
  /// En fallos A/B/C se limpia la selección; en D se conserva.
  CaptchaResult verify() {
    final r = peek();
    switch (r) {
      case CaptchaResult.empty:
      case CaptchaResult.correct:
        break;
      case CaptchaResult.incomplete:
        failedAttempts++;
      case CaptchaResult.onlyAgustina:
      case CaptchaResult.onlyMama:
      case CaptchaResult.all:
        failedAttempts++;
        selected.clear();
    }
    notifyListeners();
    return r;
  }
}
