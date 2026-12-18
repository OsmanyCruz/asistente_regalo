/// Rutas de recursos. Todas se resuelven con fallback si faltan.
enum Music {
  intro('christmas_intro'),
  investigation('investigation'),
  scanner('scanner'),
  arcade('arcade'),
  epicShower('epic_shower'),
  finale('christmas_final'),
  // Pista de baile de la tía Javi: archivo sustituible (si falta, se usa otra).
  kpop('kpop_dance', 'mp3'),
  // Salsa original generada con tool/gen_audio.dart (pista por defecto).
  salsa('dance_salsa');

  const Music(this.file, [this.ext = 'wav']);
  final String file;
  final String ext;
  String get source => 'audio/music/$file.$ext';
}

enum Sfx {
  button,
  bounce,
  escape,
  correct,
  incorrect,
  phone,
  scanner,
  counter,
  alert,
  collect,
  star,
  water,
  bubbles,
  countdown,
  victory,
  radar,
  magic,
  select,
  jingle,
  whoosh,
  heartbeat,
  confetti;

  String get source => 'audio/sfx/$name.wav';
}
