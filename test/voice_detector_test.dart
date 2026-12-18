import 'package:asistente_regalo/core/services/voice_detector.dart';
import 'package:flutter_test/flutter_test.dart';

/// Alimenta el detector con [db] constante durante [ms] (muestras de 80 ms).
VoiceEvent feed(VoiceDetector d, double db, int from, int ms) {
  var ev = VoiceEvent.none;
  for (var t = from; t < from + ms; t += 80) {
    final r = d.update(db, t);
    if (r.event != VoiceEvent.none) ev = r.event;
  }
  return ev;
}

void main() {
  const noise = -62.0;

  VoiceDetector calibrated() {
    final d = VoiceDetector();
    feed(d, noise, 0, 1300);
    expect(d.calibrated, isTrue);
    return d;
  }

  test('se calibra con el ruido ambiental', () {
    final d = calibrated();
    expect(d.noiseDb, closeTo(noise, 1));
  });

  test('una voz normal sostenida activa el éxito', () {
    final d = calibrated();
    final ev = feed(d, noise + 22, 1400, 2200);
    expect(ev, VoiceEvent.success);
  });

  test('un golpe puntual corto no activa la siguiente etapa', () {
    final d = calibrated();
    var ev = feed(d, noise + 40, 1400, 160); // 2 muestras
    ev = feed(d, noise, 1560, 3000);
    expect(ev, isNot(VoiceEvent.success));
  });

  test('huecos cortos de respiración no reinician la voz', () {
    final d = calibrated();
    var t = 1400;
    var success = false;
    for (var i = 0; i < 6 && !success; i++) {
      success = feed(d, noise + 24, t, 240) == VoiceEvent.success;
      t += 240;
      if (!success) success = feed(d, noise, t, 160) == VoiceEvent.success;
      t += 160;
    }
    expect(success, isTrue);
  });

  test('volumen bajo avisa pero no avanza', () {
    final d = calibrated();
    final ev = feed(d, noise + 7, 1400, 1500);
    expect(ev, VoiceEvent.lowVolume);
  });

  test('sin sonido avisa tras unos 4 segundos y solo una vez seguida', () {
    final d = calibrated();
    final ev = feed(d, noise, 1400, 4500);
    expect(ev, VoiceEvent.silenceHint);
    final again = feed(d, noise, 5900, 2000);
    expect(again, isNot(VoiceEvent.silenceHint));
  });

  test('un ruido ambiental alto no cuenta como voz', () {
    final d = VoiceDetector();
    feed(d, -30, 0, 1300);
    final ev = feed(d, -30, 1400, 3000);
    expect(ev, isNot(VoiceEvent.success));
  });

  test('el nivel del medidor sube con el sonido', () {
    final d = calibrated();
    var last = 0.0;
    for (var t = 1400; t < 2000; t += 80) {
      last = d.update(noise + 8, t).level;
    }
    expect(last, greaterThan(0.3));
  });

  test('la barra se llena poco a poco con la voz', () {
    final d = calibrated();
    final vals = <double>[];
    for (var t = 1400; t < 2400; t += 80) {
      vals.add(d.update(noise + 22, t).progress);
    }
    expect(vals.last, greaterThan(vals.first));
    expect(vals.last, lessThan(1));
    expect(vals.last, greaterThan(0.3));
  });
}
