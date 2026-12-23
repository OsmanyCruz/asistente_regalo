import 'package:flutter/foundation.dart';

/// ¿Se está viendo en un computador? En la web se deduce del navegador; las
/// tablets y celulares (incluido iPad) cuentan como táctiles.
bool get isDesktop => switch (defaultTargetPlatform) {
  TargetPlatform.windows ||
  TargetPlatform.macOS ||
  TargetPlatform.linux => true,
  _ => false,
};

/// En computador no hay dedo que apoyar: los textos hablan de mirar la
/// pantalla. En celular se devuelven tal cual.
const _swaps = <(String, String)>[
  (
    'Coloca tu dedo sobre el escáner y no lo levantes.',
    'Mira fijamente la pantalla y no pestañees. 👀',
  ),
  (
    'coloca tu dedo sobre el escáner para confirmar',
    'mira fijamente la pantalla para confirmar',
  ),
  ('Mamá, coloca tu dedo aquí. 👇', 'Mamá, mira fijamente la pantalla. 👀'),
  ('coloca tu dedo aquí', 'mira fijamente la pantalla'),
  ('poniendo su dedo en la pantalla. 👆', 'mirando fijamente la pantalla. 👀'),
  ('huella digital', 'tu mirada'),
  ('huella de mamá', 'la mirada de mamá'),
  (
    'Desliza el dedo para mover la cesta.',
    'Mueve el ratón para mover la cesta.',
  ),
];

String forDevice(String text) {
  if (!isDesktop) return text;
  var out = text;
  for (final (from, to) in _swaps) {
    out = out.replaceAll(from, to);
  }
  return out;
}
