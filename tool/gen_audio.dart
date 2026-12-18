// Procedural audio generator for the Christmas kids game.
// Usage (from project root): dart run tool/gen_audio.dart
// Writes 16-bit mono 22050 Hz WAV files to assets/audio/{music,sfx}.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const int sr = 22050;
const double tau = 2 * pi;
final Random rng = Random(7);

double pw(double a, double b) => pow(a, b).toDouble();
double mtof(num m) => 440.0 * pw(2.0, (m - 69) / 12.0);
double nz() => rng.nextDouble() * 2 - 1;
double frac(double x) => x - x.floorToDouble();
double tanh(double x) {
  final e = exp(2 * x);
  return (e - 1) / (e + 1);
}

Float64List zeros(double sec) => Float64List((sec * sr).round());

Float64List lp(Float64List x, double fc) {
  final a = 1 - exp(-tau * fc / sr);
  final o = Float64List(x.length);
  var y = 0.0;
  for (var i = 0; i < x.length; i++) {
    y += a * (x[i] - y);
    o[i] = y;
  }
  return o;
}

Float64List hp(Float64List x, double fc) {
  final l = lp(x, fc);
  final o = Float64List(x.length);
  for (var i = 0; i < x.length; i++) {
    o[i] = x[i] - l[i];
  }
  return o;
}

class Mix {
  final Float64List d;
  Mix(double sec) : d = zeros(sec);
  void add(Float64List s, double t, [double g = 1.0]) {
    final o = (t * sr).round();
    for (var i = 0; i < s.length; i++) {
      if (o + i >= d.length) break;
      if (o + i < 0) continue;
      d[o + i] += s[i] * g;
    }
  }

  void echo(double dt, double fb) {
    final k = (dt * sr).round();
    for (var i = k; i < d.length; i++) {
      d[i] += fb * d[i - k];
    }
  }

  void mixIn(Mix o, double g) {
    for (var i = 0; i < d.length && i < o.d.length; i++) {
      d[i] += o.d[i] * g;
    }
  }
}

// ---------------------------------------------------------------- instruments

Float64List tone(
  double f,
  double dur, {
  int wave = 0,
  double duty = 0.5,
  double a = 0.005,
  double r = 0.03,
  double decay = 0.0,
  double lpHz = 0.0,
  double vib = 0.0,
}) {
  final n = ((dur + r) * sr).round();
  final o = Float64List(n);
  var ph = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    var ff = f;
    if (vib > 0) ff *= 1 + vib * sin(tau * 5.5 * t) * min(1.0, t / 0.2);
    ph = frac(ph + ff / sr);
    double s;
    switch (wave) {
      case 1:
        s = (ph < duty ? 1.0 : -1.0) * 0.6;
        break;
      case 2:
        s = (2 * ph - 1) * 0.6;
        break;
      case 3:
        s = 1 - 4 * (ph - 0.5).abs();
        break;
      default:
        s = sin(tau * ph);
    }
    var g = t < a ? t / a : 1.0;
    if (t > dur) g *= max(0.0, 1 - (t - dur) / r);
    if (decay > 0) g *= exp(-decay * t);
    o[i] = s * g;
  }
  return lpHz > 0 ? lp(o, lpHz) : o;
}

Float64List pluck(
  double f,
  double dur, {
  double bright = 3000,
  double decay = 6,
  double cutDecay = 10,
}) {
  final n = ((dur + 0.04) * sr).round();
  final o = Float64List(n);
  var ph = 0.0, y = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    ph = frac(ph + f / sr);
    final saw = 2 * ph - 1;
    final c = 250 + bright * exp(-t * cutDecay);
    y += (1 - exp(-tau * c / sr)) * (saw - y);
    var g = exp(-decay * t) * min(1.0, t / 0.003);
    if (t > dur) g *= max(0.0, 1 - (t - dur) / 0.04);
    o[i] = y * g * 1.3;
  }
  return o;
}

Float64List bell(double f, {double ring = 0.8, double bright = 1.0}) {
  final n = (ring * sr).round();
  final o = Float64List(n);
  const ratios = [1.0, 2.76, 5.4];
  final amps = [1.0, 0.3 * bright, 0.12 * bright];
  const dec = [1.0, 1.8, 3.0];
  final k = 6.0 / ring;
  for (var p = 0; p < 3; p++) {
    final fp = f * ratios[p];
    if (fp > 9500) continue;
    for (var i = 0; i < n; i++) {
      final t = i / sr;
      o[i] += amps[p] * sin(tau * fp * t) * exp(-k * dec[p] * t);
    }
  }
  final fo = (0.01 * sr).round();
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    var g = min(1.0, t / 0.002);
    if (i > n - fo) g *= (n - i) / fo;
    o[i] *= g * 0.6;
  }
  return o;
}

Float64List padNote(
  double f,
  double dur, {
  double att = 0.35,
  double rel = 0.6,
}) {
  final n = ((dur + rel) * sr).round();
  final o = Float64List(n);
  const det = [1.0, 1.007, 0.993];
  final ph = [0.0, 0.0, 0.0];
  var sph = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    var s = 0.0;
    for (var k = 0; k < 3; k++) {
      ph[k] = frac(ph[k] + f * det[k] / sr);
      s += (2 * ph[k] - 1) * 0.3;
    }
    sph = frac(sph + f / sr);
    s += sin(tau * sph) * 0.5;
    var g = min(1.0, t / att);
    if (t > dur) g *= max(0.0, 1 - (t - dur) / rel);
    o[i] = s * g;
  }
  final c = min(1200.0, f * 5);
  return lp(lp(o, c), c);
}

Float64List kick() {
  final n = (0.28 * sr).round();
  final o = Float64List(n);
  var ph = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    ph += (45 + 110 * exp(-t * 28)) / sr;
    var g = exp(-t * 11) * min(1.0, t / 0.001);
    if (t > 0.26) g *= (0.28 - t) / 0.02;
    o[i] = (sin(tau * ph) + 0.15 * nz() * exp(-t * 200)) * g;
  }
  return o;
}

Float64List snare() {
  final n = (0.2 * sr).round();
  final o = Float64List(n);
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    o[i] =
        (nz() * exp(-t * 22) * 0.7 + sin(tau * 190 * t) * exp(-t * 30) * 0.5) *
        min(1.0, t / 0.001);
  }
  final fo = (0.02 * sr).round();
  for (var i = n - fo; i < n; i++) {
    o[i] *= (n - i) / fo;
  }
  return lp(o, 6500);
}

Float64List hat({bool open = false}) {
  final n = ((open ? 0.22 : 0.05) * sr).round();
  final o = Float64List(n);
  final k = open ? 18.0 : 90.0;
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    o[i] = nz() * exp(-t * k) * min(1.0, t / 0.0008);
  }
  final fo = (0.008 * sr).round();
  for (var i = n - fo; i < n; i++) {
    o[i] *= (n - i) / fo;
  }
  return hp(o, 5000);
}

Float64List rim() {
  final n = (0.05 * sr).round();
  final o = Float64List(n);
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    o[i] =
        (sin(tau * 1250 * t) * 0.7 + nz() * 0.4) *
        exp(-t * 110) *
        min(1.0, t / 0.0005);
  }
  final fo = (0.006 * sr).round();
  for (var i = n - fo; i < n; i++) {
    o[i] *= (n - i) / fo;
  }
  return o;
}

Float64List sleigh({double dur = 0.25}) {
  final n = (dur * sr).round();
  final o = Float64List(n);
  const fs = [3100.0, 4300.0, 5300.0, 6500.0, 7700.0];
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    var s = nz() * 0.5;
    for (final f in fs) {
      s += sin(tau * f * t) * 0.18 * (0.6 + 0.4 * sin(tau * 31 * t + f));
    }
    o[i] = s * exp(-t * 14) * min(1.0, t / 0.002);
  }
  final fo = (0.01 * sr).round();
  for (var i = n - fo; i < n; i++) {
    o[i] *= (n - i) / fo;
  }
  return hp(o, 2500);
}

Float64List brass(
  double f,
  double dur, {
  double bright = 3000,
  double vib = 0,
  double a = 0.02,
  double r = 0.06,
}) {
  final n = ((dur + r) * sr).round();
  final o = Float64List(n);
  var p1 = 0.0, p2 = 0.0, y = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    final ff = f * (1 + vib * sin(tau * 5.5 * t) * min(1.0, t / 0.25));
    p1 = frac(p1 + ff * 1.003 / sr);
    p2 = frac(p2 + ff * 0.997 / sr);
    final s = ((2 * p1 - 1) + (2 * p2 - 1)) * 0.5;
    final c = 600 + bright * (1 - exp(-t * 30));
    y += (1 - exp(-tau * c / sr)) * (s - y);
    var g = t < a ? t / a : 1.0;
    if (t > dur) g *= max(0.0, 1 - (t - dur) / r);
    o[i] = y * g * 1.4;
  }
  return o;
}

Float64List slide(double f0, double f1, double dur) {
  final n = (dur * sr).round();
  final o = Float64List(n);
  var ph = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    ph += f0 * pw(f1 / f0, t / dur) / sr;
    o[i] = sin(tau * ph) * sin(pi * t / dur);
  }
  return o;
}

// ------------------------------------------------------------------ sequencer

typedef Inst = Float64List Function(double f, double dur);

void seq(
  Mix m,
  double spb,
  double beat0,
  List<List<num>> notes,
  Inst inst,
  double g, {
  double legato = 0.92,
  int tr = 0,
}) {
  var b = beat0;
  for (final n in notes) {
    final midi = n[0];
    final len = n[1].toDouble();
    if (midi >= 0) m.add(inst(mtof(midi + tr), len * spb * legato), b * spb, g);
    b += len;
  }
}

void drums(
  Mix m,
  double spb,
  int bar0,
  int bars,
  int steps,
  double stepBeats,
  String pat,
  Float64List hit,
  double g,
) {
  for (var b = bar0; b < bar0 + bars; b++) {
    for (var s = 0; s < steps; s++) {
      final c = pat[s];
      if (c == '.') continue;
      m.add(hit, (b * steps + s) * stepBeats * spb, c == 'x' ? g : g * 0.5);
    }
  }
}

Mix newMix(double loopSec) => Mix(loopSec + 3.5);

Float64List loopFold(Mix m, double loopSec) {
  final n = (loopSec * sr).round();
  final out = Float64List(n);
  for (var i = 0; i < m.d.length; i++) {
    out[i % n] += m.d[i];
  }
  var mean = 0.0;
  for (final v in out) {
    mean += v;
  }
  mean /= n;
  var peak = 1e-9;
  for (var i = 0; i < n; i++) {
    out[i] -= mean;
    peak = max(peak, out[i].abs());
  }
  for (var i = 0; i < n; i++) {
    out[i] = tanh(2.0 * out[i] / peak);
  }
  peak = 1e-9;
  for (final v in out) {
    peak = max(peak, v.abs());
  }
  for (var i = 0; i < n; i++) {
    out[i] *= 0.8 / peak;
  }
  return out;
}

// ---------------------------------------------------------------------- music

Float64List songIntro() {
  const spb = 0.5; // 120 bpm, 3/4
  const loop = 48 * spb;
  final main = newMix(loop), bells = newMix(loop);
  const ph = <List<num>>[
    [67, 1],
    [67, .5],
    [69, .5],
    [67, .5],
    [66, .5],
    [64, 1],
    [64, 1],
    [64, 1],
    [69, 1],
    [69, .5],
    [71, .5],
    [69, .5],
    [67, .5],
    [66, 1],
    [62, 1],
    [62, 1],
    [71, 1],
    [71, .5],
    [72, .5],
    [71, .5],
    [69, .5],
    [67, 1],
    [64, 1],
    [62, .5],
    [62, .5],
    [64, 1],
    [69, 1],
    [66, 1],
    [67, 2],
    [-1, 1],
  ];
  Float64List glock(double f, double d) => bell(f, ring: 0.9, bright: 1.2);
  Float64List sq(double f, double d) =>
      tone(f, d, wave: 1, duty: 0.3, lpHz: 1600, a: 0.01, r: 0.08, decay: 1.5);
  for (final st in [0.0, 24.0]) {
    seq(
      bells,
      spb,
      st,
      [
        [62, 1],
      ],
      glock,
      0.6,
      tr: 12,
    );
    seq(bells, spb, st + 1, ph, glock, 0.6, tr: 12);
  }
  seq(main, spb, 25, ph, sq, 0.22);
  seq(
    main,
    spb,
    24,
    [
      [62, 1],
    ],
    sq,
    0.22,
  );
  bells.echo(0.375, 0.3);
  main.mixIn(bells, 1.0);
  const roots = [43, 48, 50, 50, 40, 48, 50, 43];
  const chords = [
    [55, 59, 62],
    [55, 60, 64],
    [57, 62, 66],
    [57, 62, 66],
    [55, 59, 64],
    [55, 60, 64],
    [57, 62, 66],
    [55, 59, 62],
  ];
  for (var b = 0; b < 16; b++) {
    final r = roots[b % 8];
    final bt = b * 3.0;
    main.add(pluck(mtof(r), 0.4, bright: 1400, decay: 5), bt * spb, 0.55);
    main.add(
      pluck(mtof(r + 7), 0.4, bright: 1400, decay: 5),
      (bt + 1) * spb,
      0.4,
    );
    main.add(
      pluck(mtof(r + 12), 0.4, bright: 1400, decay: 5),
      (bt + 2) * spb,
      0.4,
    );
    for (final nn in chords[b % 8]) {
      main.add(padNote(mtof(nn), 1.4, att: 0.3, rel: 0.5), bt * spb, 0.08);
    }
  }
  drums(main, spb, 0, 16, 6, 0.5, 'x.....', kick(), 0.5);
  drums(main, spb, 0, 16, 6, 0.5, '..x.x.', snare(), 0.14);
  drums(main, spb, 0, 16, 6, 0.5, 'xoxoxo', sleigh(), 0.22);
  return loopFold(main, loop);
}

Float64List songInvestigation() {
  const spb = 0.6; // 100 bpm
  const loop = 48 * spb;
  final main = newMix(loop), lead = newMix(loop);
  const walk = [
    [45, 48, 52, 48],
    [50, 53, 57, 53],
    [41, 45, 48, 45],
    [52, 56, 59, 56],
  ];
  for (var b = 0; b < 12; b++) {
    for (var k = 0; k < 4; k++) {
      main.add(
        pluck(mtof(walk[b % 4][k]), 0.2, bright: 1500, decay: 10),
        (b * 4 + k) * spb,
        0.7,
      );
    }
  }
  const motif = <List<num>>[
    [76, .5],
    [-1, .5],
    [72, .5],
    [-1, .5],
    [69, .5],
    [72, .5],
    [-1, 1],
    [74, .5],
    [-1, .5],
    [69, .5],
    [-1, .5],
    [65, .5],
    [69, .5],
    [-1, 1],
    [72, .5],
    [-1, .5],
    [69, .5],
    [-1, .5],
    [65, .5],
    [69, .5],
    [-1, 1],
    [68, .5],
    [71, .5],
    [74, .5],
    [71, .5],
    [68, .5],
    [71, .5],
    [68, 1],
  ];
  Float64List pl(double f, double d) => pluck(f, d, bright: 3500, decay: 14);
  Float64List bl(double f, double d) => bell(f, ring: 0.5);
  for (var rep = 0; rep < 3; rep++) {
    seq(lead, spb, rep * 16.0, motif, pl, 0.4, legato: 0.5);
    if (rep > 0)
      seq(lead, spb, rep * 16.0, motif, bl, 0.25, legato: 0.5, tr: 12);
  }
  lead.echo(0.45, 0.25);
  main.mixIn(lead, 1.0);
  drums(main, spb, 0, 12, 16, 0.25, '....x.......x...', rim(), 0.35);
  drums(main, spb, 0, 12, 16, 0.25, 'x.o.x.o.x.o.x.o.', hat(), 0.12);
  drums(main, spb, 0, 12, 16, 0.25, 'x.......x.......', kick(), 0.25);
  return loopFold(main, loop);
}

Float64List songScanner() {
  final spb = 60 / 110;
  final loop = 48 * spb;
  final main = newMix(loop), arp = newMix(loop), lead = newMix(loop);
  const chords = [
    [57, 60, 64, 69],
    [53, 57, 60, 65],
    [55, 60, 64, 67],
    [55, 59, 62, 67],
  ];
  const roots = [45, 41, 48, 43];
  const pat = [0, 1, 2, 3, 2, 1, 2, 3, 0, 1, 2, 3, 2, 1, 3, 2];
  for (var b = 0; b < 12; b++) {
    final ch = chords[b % 4];
    for (var s = 0; s < 16; s++) {
      final note = ch[pat[s]] + ((b % 2 == 1 && s >= 12) ? 12 : 0);
      arp.add(
        pluck(mtof(note), 0.16, bright: 2800, decay: 14),
        (b * 4 + s * 0.25) * spb,
        0.4,
      );
    }
    for (var e = 0; e < 8; e++) {
      main.add(
        tone(
          mtof(roots[b % 4] + (e % 4 == 2 ? 12 : 0)),
          spb * 0.4,
          wave: 2,
          lpHz: 420,
          a: 0.004,
          r: 0.03,
        ),
        (b * 4 + e * 0.5) * spb,
        0.5,
      );
    }
    if (b >= 4) {
      for (final nn in ch.take(3)) {
        main.add(
          padNote(mtof(nn - 12), 4 * spb - 0.2, att: 0.5, rel: 0.5),
          b * 4 * spb,
          0.07,
        );
      }
    }
  }
  arp.echo(0.75 * spb, 0.4);
  main.mixIn(arp, 1.0);
  const lm = <List<num>>[
    [-1, 8],
    [76, 1],
    [-1, .5],
    [76, .5],
    [72, 1],
    [74, 1],
    [71, 2],
    [-1, 2],
  ];
  for (var rep = 1; rep < 3; rep++) {
    seq(
      lead,
      spb,
      rep * 16.0,
      lm,
      (f, d) => tone(f, d, wave: 1, lpHz: 1500, a: 0.01, r: 0.15, vib: 0.01),
      0.22,
    );
  }
  lead.echo(0.75 * spb, 0.45);
  main.mixIn(lead, 1.0);
  drums(main, spb, 0, 12, 16, 0.25, 'x...x...x...x...', kick(), 0.6);
  drums(main, spb, 0, 12, 16, 0.25, '..x...x...x...x.', hat(), 0.14);
  drums(main, spb, 4, 8, 16, 0.25, '....x.......x...', snare(), 0.15);
  return loopFold(main, loop);
}

Float64List songArcade() {
  final spb = 60 / 140;
  final loop = 64 * spb;
  final main = newMix(loop);
  const a = <List<num>>[
    [72, .5],
    [76, .5],
    [79, .5],
    [76, .5],
    [72, .5],
    [76, .5],
    [79, 1],
    [79, .5],
    [77, .5],
    [74, .5],
    [77, .5],
    [71, .5],
    [74, .5],
    [79, 1],
    [76, .5],
    [72, .5],
    [69, .5],
    [72, .5],
    [76, .5],
    [79, .5],
    [81, 1],
    [77, .5],
    [76, .5],
    [74, .5],
    [72, .5],
    [69, 1],
    [72, 1],
  ];
  const b = <List<num>>[
    [76, 1],
    [76, .5],
    [79, .5],
    [84, 1],
    [79, 1],
    [83, 1],
    [79, .5],
    [74, .5],
    [79, 2],
    [81, 1],
    [79, .5],
    [76, .5],
    [72, 1],
    [76, 1],
    [77, 1],
    [76, .5],
    [74, .5],
    [72, .5],
    [74, .5],
    [72, 1],
  ];
  Float64List sq(double f, double d) =>
      tone(f, d, wave: 1, duty: 0.5, a: 0.003, r: 0.02, lpHz: 5000);
  for (var rep = 0; rep < 2; rep++) {
    seq(main, spb, rep * 32.0, a, sq, 0.3, legato: 0.9);
    seq(main, spb, rep * 32.0 + 16, b, sq, 0.3, legato: 0.9);
  }
  const roots = [48, 43, 45, 41];
  const arps = [
    [60, 64, 67, 72],
    [59, 62, 67, 71],
    [57, 60, 64, 69],
    [57, 60, 65, 69],
  ];
  for (var bar = 0; bar < 16; bar++) {
    for (var e = 0; e < 8; e++) {
      final off = (e == 2 || e == 6) ? 12 : 0;
      main.add(
        tone(
          mtof(roots[bar % 4] + off),
          spb * 0.45,
          wave: 3,
          a: 0.003,
          r: 0.02,
        ),
        (bar * 4 + e * 0.5) * spb,
        0.5,
      );
    }
    if (bar >= 8) {
      for (var s = 0; s < 16; s++) {
        main.add(
          tone(
            mtof(arps[bar % 4][s % 4]),
            spb * 0.2,
            wave: 1,
            duty: 0.125,
            a: 0.002,
            r: 0.02,
            lpHz: 4000,
          ),
          (bar * 4 + s * 0.25) * spb,
          0.1,
        );
      }
    }
  }
  drums(main, spb, 0, 16, 16, 0.25, 'x.......x.x.....', kick(), 0.7);
  drums(main, spb, 0, 16, 16, 0.25, '....x.......x...', snare(), 0.4);
  drums(main, spb, 0, 16, 16, 0.25, 'x.x.x.x.x.x.x.x.', hat(), 0.15);
  return loopFold(main, loop);
}

// Salsa original para el baile con la tía Javi (100 bpm, son clave 3-2).
// Progresión Am - Dm - E7 - Am; 8 compases en bucle (19,2 s).
Float64List songSalsa() {
  final spb = 60 / 100;
  const bars = 8;
  final loop = bars * 4 * spb;
  final m = newMix(loop);
  final st = spb / 4; // un 16avo

  // chords por compás (midi, voicing medio) y raíz del bajo
  const chords = <List<int>>[
    [57, 60, 64, 69], // Am
    [57, 62, 65, 69], // Dm
    [56, 59, 62, 64], // E7
    [57, 60, 64, 69], // Am
  ];
  const roots = [45, 38, 40, 45];
  const fifths = [52, 45, 47, 52];

  final conga = tone(190, 0.18, decay: 16, a: 0.002, r: 0.02);
  final congaHi = tone(310, 0.12, decay: 22, a: 0.002, r: 0.02);
  final slapC = hp(Float64List.fromList(rim()), 1500);
  final cow = tone(
    780,
    0.16,
    wave: 1,
    duty: 0.35,
    decay: 26,
    a: 0.001,
    r: 0.02,
    lpHz: 3200,
  );
  final cowLow = tone(
    560,
    0.16,
    wave: 1,
    duty: 0.35,
    decay: 26,
    a: 0.001,
    r: 0.02,
    lpHz: 2600,
  );
  final clave = tone(2100, 0.07, decay: 45, a: 0.0008, r: 0.01);

  for (var bar = 0; bar < bars; bar++) {
    final c = bar % 4;
    final t0 = bar * 4 * spb;
    // clave 3-2: compás par 0,3,6 ; impar 4,8
    final claveSteps = bar.isEven ? [0, 3, 6, 10, 12] : [4, 8];
    // (versión sencilla: 3 golpes + 2 golpes)
    for (final s in (bar.isEven ? [0, 3, 6] : [4, 8])) {
      m.add(clave, t0 + s * st, 0.55);
    }
    if (claveSteps.isEmpty) continue;
    // campana en corcheas
    for (var s = 0; s < 16; s += 2) {
      m.add((s % 4 == 0) ? cow : cowLow, t0 + s * st, bar >= 2 ? 0.16 : 0.0);
    }
    // conga tumbao: slap en 2 y 4, abiertas en el "y"
    for (final s in [2, 6, 8, 12, 14]) {
      m.add(
        s == 4 || s == 12 ? slapC : (s.isEven && s != 8 ? congaHi : conga),
        t0 + s * st,
        0.42,
      );
    }
    m.add(slapC, t0 + 4 * st, 0.3);
    m.add(slapC, t0 + 12 * st, 0.3);
    // bajo tumbao: anticipa el tiempo 3 y el 1 siguiente
    m.add(
      tone(mtof(roots[c]), spb * 0.9, decay: 3.2, a: 0.004, r: 0.04, lpHz: 700),
      t0 + 6 * st,
      0.95,
    );
    m.add(
      tone(mtof(fifths[c]), spb * 0.5, decay: 4, a: 0.004, r: 0.04, lpHz: 700),
      t0 + 8 * st,
      0.8,
    );
    m.add(
      tone(mtof(roots[c]), spb * 0.45, decay: 4, a: 0.004, r: 0.04, lpHz: 700),
      t0 + 14 * st,
      0.8,
    );
    // piano montuno sincopado
    final ch = chords[c];
    final order = [0, 2, 1, 3, 2, 1];
    final steps = [0, 3, 6, 8, 11, 14];
    for (var k = 0; k < steps.length; k++) {
      m.add(
        pluck(mtof(ch[order[k]] + 12), spb * 0.4, bright: 3800, decay: 7),
        t0 + steps[k] * st,
        0.42,
      );
    }
    // timbal / güiro suave: hi-hat
    for (var s = 0; s < 16; s += 2) {
      m.add(hat(), t0 + s * st, 0.07);
    }
    // metales: golpes en los compases 3-4 y 7-8
    if (bar % 4 >= 2) {
      for (final s in [0, 6, 10]) {
        for (final n in [ch[0] + 12, ch[1] + 12, ch[3]]) {
          m.add(
            tone(
              mtof(n),
              spb * 0.32,
              wave: 2,
              a: 0.01,
              r: 0.05,
              lpHz: 2300,
              vib: 0.004,
            ),
            t0 + s * st,
            0.1,
          );
        }
      }
    }
  }

  // melodía alegre en la segunda mitad (compases 5-8), notas de La menor
  const melody = <List<num>>[
    [81, .5],
    [84, .5],
    [88, 1],
    [86, .5],
    [84, .5],
    [81, 1],
    [77, .5],
    [81, .5],
    [84, 1],
    [83, .5],
    [81, .5],
    [77, 1],
    [76, .5],
    [80, .5],
    [83, 1],
    [80, .5],
    [83, .5],
    [86, 1],
    [84, 1.5],
    [81, .5],
    [81, 2],
  ];
  seq(
    m,
    spb,
    16,
    melody,
    (f, d) => tone(f, d, wave: 2, a: 0.01, r: 0.05, lpHz: 3000, vib: 0.006),
    0.2,
    legato: 0.85,
  );
  return loopFold(m, loop);
}

Float64List songEpic() {
  const spb = 0.4; // 150 bpm
  const loop = 64 * spb;
  final main = newMix(loop);
  const roots = [50, 46, 43, 45];
  const stabs = [
    [62, 65, 69],
    [58, 62, 65],
    [58, 62, 67],
    [57, 61, 64],
  ];
  for (var bar = 0; bar < 16; bar++) {
    final c = bar % 4;
    for (var e = 0; e < 8; e++) {
      final off = (e == 2 || e == 6) ? 12 : 0;
      main.add(
        tone(
          mtof(roots[c] + off),
          spb * 0.45,
          wave: 2,
          lpHz: 700,
          a: 0.004,
          r: 0.03,
        ),
        (bar * 4 + e * 0.5) * spb,
        0.45,
      );
    }
    for (final bt in [0.0, 1.5, 2.0, 3.5]) {
      for (final nn in stabs[c]) {
        main.add(
          brass(
            mtof(nn + 12),
            0.3 * spb + (bt == 0 ? 0.25 * spb : 0),
            bright: 3000,
          ),
          (bar * 4 + bt) * spb,
          0.15,
        );
      }
    }
  }
  const lead = <List<num>>[
    [69, 1],
    [74, 1],
    [77, .5],
    [76, .5],
    [74, 1],
    [70, 1.5],
    [74, .5],
    [77, 1],
    [82, 1],
    [79, 1],
    [77, .5],
    [74, .5],
    [70, 1],
    [74, 1],
    [73, 1],
    [76, 1],
    [81, 1.5],
    [-1, .5],
  ];
  for (var rep = 1; rep < 4; rep++) {
    seq(
      main,
      spb,
      rep * 16.0,
      lead,
      (f, d) => brass(f, d, bright: 3500, vib: 0.006, r: 0.08),
      0.25,
      legato: 0.95,
    );
  }
  main.add(slide(600, 2400, 0.7), (31 * 2) * spb, 0.18);
  main.add(slide(2000, 400, 0.7), (63 * 1.0 - 0.0) * spb - 0.2, 0.18);
  drums(main, spb, 0, 16, 16, 0.25, 'x..x..x.x..x..x.', kick(), 0.9);
  for (var bar = 0; bar < 16; bar++) {
    drums(
      main,
      spb,
      bar,
      1,
      16,
      0.25,
      bar % 4 == 3 ? '....x...x.x.xxxx' : '....x.......x...',
      snare(),
      0.5,
    );
  }
  drums(main, spb, 0, 16, 16, 0.25, 'x.x.x.x.x.x.x.x.', hat(), 0.14);
  return loopFold(main, loop);
}

Float64List songFinal() {
  final spe = 60 / (66 * 3); // eighth note
  final loop = 96 * spe;
  final main = newMix(loop), bells = newMix(loop);
  const mel = <List<num>>[
    [67, 3],
    [69, 1],
    [67, 2],
    [64, 6],
    [67, 3],
    [69, 1],
    [67, 2],
    [64, 6],
    [74, 4],
    [71, 2],
    [72, 6],
    [69, 3],
    [72, 1],
    [71, 1],
    [69, 1],
    [67, 6],
    [67, 3],
    [69, 1],
    [67, 2],
    [64, 6],
    [74, 3],
    [77, 1],
    [74, 1],
    [71, 1],
    [72, 6],
    [76, 3],
    [72, 1],
    [67, 1],
    [64, 1],
    [67, 3],
    [65, 1],
    [62, 2],
    [60, 6],
    [-1, 6],
  ];
  seq(
    bells,
    spe,
    0,
    mel,
    (f, d) => bell(f, ring: max(1.2, d + 0.6), bright: 0.6),
    0.55,
    legato: 1.0,
  );
  const prog = [
    'C',
    'C',
    'C',
    'C',
    'G',
    'C',
    'F',
    'G',
    'C',
    'C',
    'G',
    'C',
    'C',
    'G',
    'C',
    'C',
  ];
  const ch = {
    'C': [48, 52, 55],
    'G': [47, 50, 55],
    'F': [48, 53, 57],
  };
  const rt = {'C': 36, 'G': 43, 'F': 41};
  const arpIdx = [0, 1, 2, 1, 2, 1];
  for (var b = 0; b < 16; b++) {
    final c = ch[prog[b]]!;
    for (final nn in c) {
      main.add(
        padNote(mtof(nn), 6 * spe, att: 0.5, rel: 0.6),
        b * 6 * spe,
        0.11,
      );
    }
    final bs = tone(mtof(rt[prog[b]]!), 2.8 * spe, a: 0.03, r: 0.2);
    main.add(bs, b * 6 * spe, 0.3);
    main.add(bs, (b * 6 + 3) * spe, 0.22);
    for (var e = 0; e < 6; e++) {
      bells.add(
        bell(mtof(c[arpIdx[e]] + 24), ring: 0.7, bright: 0.5),
        (b * 6 + e) * spe,
        0.14,
      );
    }
  }
  bells.echo(0.6, 0.38);
  main.mixIn(bells, 1.0);
  return loopFold(main, loop);
}

// ------------------------------------------------------------------------ sfx

Float64List finish(
  Float64List x, {
  double fin = 0.002,
  double fout = 0.01,
  double peak = 0.9,
}) {
  final n = x.length;
  final fi = max(1, (fin * sr).round());
  final fo = max(1, (fout * sr).round());
  var p = 1e-9;
  for (var i = 0; i < n; i++) {
    if (i < fi) x[i] *= 0.5 - 0.5 * cos(pi * i / fi);
    if (i >= n - fo) x[i] *= 0.5 - 0.5 * cos(pi * (n - 1 - i) / fo);
    if (x[i].isNaN) x[i] = 0;
    p = max(p, x[i].abs());
  }
  for (var i = 0; i < n; i++) {
    x[i] *= peak / p;
  }
  return x;
}

Float64List bpNoise(
  double dur,
  double Function(double) fc,
  double Function(double) amp, {
  double q = 0.4,
}) {
  final n = (dur * sr).round();
  final o = Float64List(n);
  var low = 0.0, band = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    final f = 2 * sin(pi * min(fc(t), sr * 0.2) / sr);
    low += f * band;
    final high = nz() - low - q * band;
    band += f * high;
    o[i] = band * amp(t);
  }
  return o;
}

Float64List sfxButton() {
  final o = zeros(0.1);
  var ph = 0.0;
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    ph += (250 + 650 * exp(-t * 18)) / sr;
    o[i] =
        sin(tau * ph) * exp(-t * 38) * min(1.0, t / 0.002) +
        0.2 * nz() * exp(-t * 300);
  }
  return finish(o, fout: 0.015);
}

Float64List sfxBounce() {
  final o = zeros(0.35);
  var ph = 0.0;
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    final f =
        (130 + 500 * exp(-t * 8)) *
        (1 + 0.18 * sin(tau * 20 * t) * exp(-t * 5));
    ph += f / sr;
    o[i] =
        (sin(tau * ph) + 0.3 * sin(tau * 2 * ph)) *
        exp(-t * 6) *
        min(1.0, t / 0.004);
  }
  return finish(o, fout: 0.04);
}

Float64List sfxEscape() {
  final w = bpNoise(
    0.4,
    (t) => 400 + 3000 * pow(t / 0.4, 2).toDouble(),
    (t) => pow(sin(pi * t / 0.4), 1.5).toDouble(),
    q: 0.6,
  );
  var ph = 0.0;
  for (var i = 0; i < w.length; i++) {
    final t = i / sr;
    ph += 500 * pw(5.6, min(t / 0.3, 1.0)) / sr;
    w[i] = w[i] * 0.5 + sin(tau * ph) * sin(pi * min(t / 0.4, 1.0)) * 0.35;
  }
  return finish(lp(w, 6000), fout: 0.03);
}

Float64List sfxCorrect() {
  final m = Mix(0.6);
  const fs = [659.25, 783.99, 1046.5];
  for (var k = 0; k < 3; k++) {
    final t = k * 0.11;
    m.add(bell(fs[k], ring: 0.6 - t, bright: 1.3), t);
  }
  return finish(m.d, fout: 0.03);
}

Float64List sfxIncorrect() {
  final m = Mix(0.6);
  const notes = [
    [311.1, 0.0, 0.12],
    [277.2, 0.12, 0.12],
    [233.1, 0.24, 0.12],
    [196.0, 0.36, 0.24],
  ];
  for (var k = 0; k < 4; k++) {
    final f = notes[k][0], t0 = notes[k][1], d = notes[k][2];
    final n = (d * sr).round();
    final o = Float64List(n);
    var ph = 0.0, y1 = 0.0, y2 = 0.0;
    for (var i = 0; i < n; i++) {
      final t = i / sr;
      var ff = f * (1 - (k == 3 ? 0.15 : 0.05) * t / d);
      if (k == 3) ff *= 1 + 0.05 * sin(tau * 7 * t);
      ph = frac(ph + ff / sr);
      final c = 350 + 1400 * sin(pi * t / d);
      final a = 1 - exp(-tau * c / sr);
      y1 += a * ((2 * ph - 1) - y1);
      y2 += a * (y1 - y2);
      o[i] = y2 * min(1.0, t / 0.01) * min(1.0, (d - t) / 0.03);
    }
    m.add(o, t0);
  }
  return finish(m.d, fout: 0.02);
}

Float64List sfxPhone() {
  final o = zeros(2.0);
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    double e = 0;
    for (final s in [0.0, 0.6]) {
      if (t >= s && t < s + 0.4) {
        e = min(1.0, min((t - s) / 0.01, (s + 0.4 - t) / 0.015));
      }
    }
    final am = 0.55 + 0.45 * sin(tau * 25 * t);
    o[i] = (sin(tau * 750 * t) + sin(tau * 950 * t)) * 0.5 * am * e;
  }
  return finish(o, fin: 0.003, fout: 0.02);
}

Float64List sfxScanner() {
  final o = zeros(1.5);
  var ph = 0.0, sw = 0.0, y = 0.0;
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    final f = 110 * pw(4.0, t / 1.5);
    ph += f / sr;
    sw = frac(sw + f / sr);
    final c = 600 + 1500 * t;
    y += (1 - exp(-tau * c / sr)) * ((2 * sw - 1) - y);
    final env = pow(sin(pi * t / 1.5), 2).toDouble();
    final pos = t % 0.125;
    final tick = sin(tau * 2200 * pos) * exp(-pos * 250) * 0.3;
    o[i] = (sin(tau * ph) * 0.6 + y * 0.3) * env + tick;
  }
  return finish(o, fin: 0.003, fout: 0.01);
}

Float64List sfxCounter() {
  final o = zeros(0.06);
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    o[i] = (sin(tau * 1400 * t) + 0.3 * sin(tau * 2800 * t)) * exp(-t * 60);
  }
  return finish(o, fin: 0.001, fout: 0.008);
}

Float64List sfxAlert() {
  final o = zeros(1.6);
  var fc = 660.0, ph = 0.0;
  final k = 1 - exp(-1 / (sr * 0.02));
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    final target = (t ~/ 0.4) % 2 == 0 ? 660.0 : 880.0;
    fc += (target - fc) * k;
    ph += fc / sr;
    o[i] = sin(tau * ph) + 0.2 * sin(tau * 3 * ph);
  }
  return finish(lp(o, 3000), fin: 0.01, fout: 0.04);
}

Float64List sfxCollect() {
  final o = zeros(0.2);
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    final second = t >= 0.07;
    final f = second ? 1568.0 : 1175.0;
    final lt = second ? t - 0.07 : t;
    o[i] =
        (sin(tau * f * t) + 0.3 * sin(tau * 2 * f * t)) *
        exp(-lt * (second ? 16 : 25)) *
        min(1.0, lt / 0.002);
  }
  return finish(o, fout: 0.03);
}

Float64List sfxStar() {
  final m = Mix(0.7);
  const fs = [1046.5, 1318.5, 1568.0, 2093.0, 2637.0];
  for (var k = 0; k < 5; k++) {
    final t = k * 0.075;
    m.add(bell(fs[k], ring: 0.7 - t, bright: 1.5), t);
  }
  return finish(m.d, fout: 0.03);
}

Float64List sfxWater() {
  final r = Random(3);
  final o = bpNoise(
    0.7,
    (t) => 3500 * exp(-t * 5) + 500,
    (t) => exp(-t * 7) * min(1.0, t / 0.004),
    q: 0.6,
  );
  final m = Mix(0.7);
  m.mixIn(Mix(0.7)..d.setAll(0, o), 1.0);
  const times = [0.05, 0.12, 0.2, 0.3, 0.38, 0.5];
  for (var k = 0; k < times.length; k++) {
    final f0 = 350 + r.nextDouble() * 550;
    final n = (0.06 * sr).round();
    final b = Float64List(n);
    var ph = 0.0;
    for (var i = 0; i < n; i++) {
      final u = i / n;
      ph += f0 * (1 + 1.2 * u) / sr;
      b[i] = sin(tau * ph) * sin(pi * u);
    }
    m.add(b, times[k], 0.5 * (1 - k * 0.1));
  }
  return finish(m.d, fout: 0.05);
}

Float64List sfxBubbles() {
  final m = Mix(0.8);
  const times = [0.0, 0.1, 0.22, 0.34, 0.47, 0.58, 0.68];
  const f0s = [500.0, 700.0, 600.0, 900.0, 750.0, 520.0, 820.0];
  const gs = [1.0, 0.8, 0.9, 0.7, 0.85, 0.6, 0.7];
  for (var k = 0; k < 7; k++) {
    final n = (0.07 * sr).round();
    final b = Float64List(n);
    var ph = 0.0;
    for (var i = 0; i < n; i++) {
      final u = i / n;
      ph += f0s[k] * (1 + 0.9 * u) / sr;
      b[i] = sin(tau * ph) * exp(-u * 3) * min(1.0, u * 10) * (1 - u);
    }
    m.add(b, times[k], gs[k]);
  }
  return finish(lp(m.d, 3500), fout: 0.04);
}

Float64List sfxCountdown() {
  final o = tone(880, 0.2, a: 0.005, r: 0.05);
  final h = tone(1760, 0.2, a: 0.005, r: 0.05);
  for (var i = 0; i < o.length; i++) {
    o[i] += 0.25 * h[i];
  }
  return finish(o, fout: 0.03);
}

Float64List sfxVictory() {
  final m = Mix(2.5);
  const run = [392.0, 523.25, 659.25, 783.99];
  const rt = [0.0, 0.16, 0.32, 0.48];
  for (var k = 0; k < 4; k++) {
    m.add(brass(run[k], k == 3 ? 0.2 : 0.12, bright: 3000), rt[k], 0.4);
  }
  m.add(kick(), 0.0, 0.5);
  m.add(kick(), 0.8, 0.6);
  for (final f in [523.25, 659.25, 783.99, 1046.5]) {
    m.add(brass(f, 1.3, bright: 3200, vib: 0.004, r: 0.35), 0.8, 0.28);
  }
  m.add(brass(130.8, 1.3, bright: 800, r: 0.35), 0.8, 0.4);
  const bf = [1046.5, 1318.5, 1568.0];
  for (var k = 0; k < 3; k++) {
    m.add(bell(bf[k], ring: 1.4), 0.8, 0.25);
  }
  const sp = [1.2, 1.35, 1.5, 1.65, 1.8];
  const sf = [2093.0, 2637.0, 3136.0, 2637.0, 2093.0];
  for (var k = 0; k < 5; k++) {
    m.add(bell(sf[k], ring: 0.5, bright: 1.2), sp[k], 0.18);
  }
  return finish(m.d, fout: 0.08);
}

Float64List sfxRadar() {
  final m = Mix(1.2);
  final n = (0.5 * sr).round();
  final p = Float64List(n);
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    p[i] =
        sin(tau * 1050 * t) * exp(-t * 14) * min(1.0, t / 0.003) +
        0.2 * sin(tau * 2100 * t) * exp(-t * 20);
  }
  m.add(p, 0.0, 1.0);
  m.add(lp(p, 2500), 0.4, 0.45);
  m.add(lp(p, 1800), 0.8, 0.2);
  return finish(m.d, fout: 0.05);
}

Float64List sfxMagic() {
  final m = Mix(1.0);
  const sc = [0, 2, 4, 7, 9];
  for (var k = 0; k < 14; k++) {
    final f = 523.25 * pw(2.0, (sc[k % 5] + 12 * (k ~/ 5)) / 12.0);
    final t = k * 0.055;
    m.add(
      bell(f, ring: min(0.45, 1.0 - t), bright: 1.5),
      t,
      0.4 + 0.5 * k / 13,
    );
  }
  m.add(slide(400, 3000, 0.8), 0.0, 0.12);
  return finish(m.d, fout: 0.06);
}

Float64List sfxSelect() {
  final o = zeros(0.12);
  for (var i = 0; i < o.length; i++) {
    final t = i / sr;
    final second = t >= 0.05;
    final lt = second ? t - 0.05 : t;
    final f = second ? 1500.0 : 1000.0;
    o[i] = sin(tau * f * t) * exp(-lt * 30) * min(1.0, lt / 0.002);
  }
  return finish(o, fout: 0.02);
}

Float64List sfxJingle() {
  final m = Mix(0.8);
  const ts = [0.0, 0.06, 0.11, 0.19, 0.25, 0.33, 0.42, 0.53, 0.66];
  const gs = [1.0, 0.7, 0.9, 0.6, 0.8, 0.5, 0.55, 0.4, 0.3];
  for (var k = 0; k < ts.length; k++) {
    m.add(sleigh(dur: 0.25), ts[k], gs[k]);
  }
  return finish(m.d, fout: 0.06);
}

Float64List sfxWhoosh() {
  final o = bpNoise(
    0.35,
    (t) => 300 + 2600 * sin(pi * t / 0.35),
    (t) => pow(sin(pi * t / 0.35), 2).toDouble(),
    q: 0.7,
  );
  return finish(lp(o, 4000), fout: 0.03);
}

Float64List sfxHeartbeat() {
  final m = Mix(0.8);
  Float64List thump() {
    final n = (0.25 * sr).round();
    final o = Float64List(n);
    var ph = 0.0;
    for (var i = 0; i < n; i++) {
      final t = i / sr;
      ph += (48 + 55 * exp(-t * 30)) / sr;
      o[i] = sin(tau * ph) * exp(-t * 16) * min(1.0, t / 0.004);
    }
    return o;
  }

  final th = thump();
  m.add(th, 0.0, 1.0);
  m.add(th, 0.23, 0.75);
  m.add(bell(2093, ring: 0.35), 0.45, 0.3);
  m.add(bell(2637, ring: 0.25), 0.55, 0.22);
  return finish(m.d, fout: 0.05);
}

Float64List sfxConfetti() {
  final r = Random(11);
  final o = zeros(0.8);
  var ph = 0.0;
  final pn = (0.1 * sr).round();
  final pop = Float64List(pn);
  for (var i = 0; i < pn; i++) {
    final t = i / sr;
    pop[i] = nz() * exp(-t * 60) * 0.9;
  }
  final popL = lp(pop, 4000);
  for (var i = 0; i < pn; i++) {
    final t = i / sr;
    ph += (180 * exp(-t * 20) + 60) / sr;
    o[i] += popL[i] + sin(tau * ph) * exp(-t * 40) * 0.6;
  }
  for (var k = 0; k < 40; k++) {
    final t = 0.05 + pow(r.nextDouble(), 1.8).toDouble() * 0.7;
    final amp = 0.5 * (1 - t / 0.8) * (0.4 + 0.6 * r.nextDouble());
    final s0 = (t * sr).round();
    for (var j = 0; j < (0.003 * sr).round() && s0 + j < o.length; j++) {
      o[s0 + j] += nz() * amp * exp(-j / (0.001 * sr));
    }
  }
  return finish(hp(o, 300), fout: 0.06);
}

// ----------------------------------------------------------------------- main

void writeWav(String path, Float64List x) {
  final n = x.length;
  final bd = ByteData(44 + n * 2);
  void s(int o, String t) {
    for (var k = 0; k < t.length; k++) {
      bd.setUint8(o + k, t.codeUnitAt(k));
    }
  }

  s(0, 'RIFF');
  bd.setUint32(4, 36 + n * 2, Endian.little);
  s(8, 'WAVE');
  s(12, 'fmt ');
  bd.setUint32(16, 16, Endian.little);
  bd.setUint16(20, 1, Endian.little);
  bd.setUint16(22, 1, Endian.little);
  bd.setUint32(24, sr, Endian.little);
  bd.setUint32(28, sr * 2, Endian.little);
  bd.setUint16(32, 2, Endian.little);
  bd.setUint16(34, 16, Endian.little);
  s(36, 'data');
  bd.setUint32(40, n * 2, Endian.little);
  for (var i = 0; i < n; i++) {
    final v = (x[i] * 32767).round().clamp(-32767, 32767).toInt();
    bd.setInt16(44 + i * 2, v, Endian.little);
  }
  File(path).writeAsBytesSync(bd.buffer.asUint8List());
}

void main(List<String> args) {
  Directory('assets/audio/music').createSync(recursive: true);
  Directory('assets/audio/sfx').createSync(recursive: true);
  final music = <String, Float64List Function()>{
    'christmas_intro': songIntro,
    'investigation': songInvestigation,
    'scanner': songScanner,
    'arcade': songArcade,
    'epic_shower': songEpic,
    'christmas_final': songFinal,
    'dance_salsa': songSalsa,
  };
  final sfx = <String, Float64List Function()>{
    'button': sfxButton,
    'bounce': sfxBounce,
    'escape': sfxEscape,
    'correct': sfxCorrect,
    'incorrect': sfxIncorrect,
    'phone': sfxPhone,
    'scanner': sfxScanner,
    'counter': sfxCounter,
    'alert': sfxAlert,
    'collect': sfxCollect,
    'star': sfxStar,
    'water': sfxWater,
    'bubbles': sfxBubbles,
    'countdown': sfxCountdown,
    'victory': sfxVictory,
    'radar': sfxRadar,
    'magic': sfxMagic,
    'select': sfxSelect,
    'jingle': sfxJingle,
    'whoosh': sfxWhoosh,
    'heartbeat': sfxHeartbeat,
    'confetti': sfxConfetti,
  };
  if (args.contains('salsa')) {
    final x = songSalsa();
    writeWav('assets/audio/music/dance_salsa.wav', x);
    stdout.writeln('dance_salsa.wav ${(x.length / sr).toStringAsFixed(2)}s');
    return;
  }
  music.forEach((name, fn) {
    final x = fn();
    writeWav('assets/audio/music/$name.wav', x);
    stdout.writeln('music/$name.wav ${(x.length / sr).toStringAsFixed(2)}s');
  });
  sfx.forEach((name, fn) {
    final x = fn();
    writeWav('assets/audio/sfx/$name.wav', x);
    stdout.writeln('sfx/$name.wav ${(x.length / sr).toStringAsFixed(2)}s');
  });
}
