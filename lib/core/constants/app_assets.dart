/// Rutas de recursos. Todas se resuelven con fallback si faltan.
enum Music {
  intro('christmas_intro'),
  investigation('investigation'),
  scanner('scanner'),
  arcade('arcade'),
  epicShower('epic_shower'),
  finale('christmas_final');

  const Music(this.file);
  final String file;
  String get source => 'audio/music/$file.wav';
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
