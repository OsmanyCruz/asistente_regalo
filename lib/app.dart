import 'package:flutter/material.dart';

import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'features/adventure/adventure_screen.dart';
import 'features/splash/splash_screen.dart';

class GiftApp extends StatefulWidget {
  /// [splash]: pantalla de carga inicial (las pruebas la desactivan).
  const GiftApp({super.key, this.splash = true});
  final bool splash;

  @override
  State<GiftApp> createState() => _GiftAppState();
}

class _GiftAppState extends State<GiftApp> {
  late bool _loading = widget.splash;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: S.appName,
    debugShowCheckedModeBanner: false,
    theme: AppTheme.theme,
    home: _loading
        ? SplashScreen(onStart: () => setState(() => _loading = false))
        : const AdventureScreen(),
    builder: (context, child) =>
        Stack(children: [child ?? const SizedBox(), const _EmojiWarmup()]),
  );
}

/// En la web la fuente de emojis se descarga la primera vez que se usa. Se
/// "dibuja" un texto con los emojis del juego (casi invisible, en una esquina)
/// nada más abrir la app para que, cuando aparezcan en pantalla, ya estén.
class _EmojiWarmup extends StatelessWidget {
  const _EmojiWarmup();

  static const _emojis =
      '😎🤔🎁💡❤️🎄🎅✅🔒📡📞🛰️📍🚨🤫😂🥳🏆⚔️💃🥰💋🎵🔍🔬👀👧👩🙄😱🤞👋😄👍➜🔓💪🫡🎶🤝🔥😭💇✨❌📩✉️👆📋⏱️🔁😳😈🤐';

  @override
  Widget build(BuildContext context) => const Positioned(
    left: 0,
    top: 0,
    width: 2,
    height: 2,
    child: IgnorePointer(
      child: ClipRect(
        child: Opacity(
          opacity: 0.01,
          child: Text(
            _emojis,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(fontSize: 8, decoration: TextDecoration.none),
          ),
        ),
      ),
    ),
  );
}
