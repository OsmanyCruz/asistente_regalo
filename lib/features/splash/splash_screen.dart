import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/art/art.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/responsive.dart';
import '../../core/widgets/animated_button.dart';
import '../../core/widgets/scene_background.dart';

/// Pantalla de carga inicial: descarga y deja listos TODOS los sonidos, todas
/// las músicas y las imágenes antes de empezar, para que luego todo vaya
/// fluido. Además el toque final sirve para que el navegador permita el audio.
/// Nunca se queda pegada: si algo tarda o falla, el botón aparece igualmente.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onStart});
  final VoidCallback onStart;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  double _progress = 0;
  bool _ready = false;
  bool _started = false;
  Timer? _safety;

  @override
  void initState() {
    super.initState();
    // Seguro: pase lo que pase, a los 25 s se puede empezar.
    _safety = Timer(const Duration(seconds: 25), _markReady);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _safety?.cancel();
    super.dispose();
  }

  void _markReady() {
    if (!mounted || _ready) return;
    setState(() {
      _ready = true;
      _progress = 1;
    });
  }

  Future<void> _load() async {
    final audio = AudioService.instance;
    try {
      final images = await _imageAssets();
      final sources = <String>[
        for (final s in Sfx.values) s.source,
        for (final m in Music.values) m.source,
      ];
      final total = sources.length + images.length + 1;
      var done = 0;
      void tick() {
        done++;
        if (mounted && !_ready) setState(() => _progress = done / total);
      }

      // Reproductores de efectos listos.
      await audio.warmUp();
      tick();
      // Sonidos y músicas: se descargan a la caché del navegador / app.
      for (final src in sources) {
        try {
          await rootBundle.load('assets/$src');
        } catch (_) {} // p. ej. la pista opcional de baile
        tick();
      }
      try {
        await AudioCache.instance.loadAll([
          for (final s in Sfx.values) s.source,
        ]);
      } catch (_) {}
      // Imágenes decodificadas.
      for (final img in images) {
        if (!mounted) return;
        try {
          await precacheImage(AssetImage(img), context);
        } catch (_) {}
        tick();
      }
    } catch (_) {}
    _markReady();
  }

  Future<List<String>> _imageAssets() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      return manifest
          .listAssets()
          .where(
            (a) =>
                a.startsWith('assets/images/') &&
                RegExp(
                  r'\.(png|jpe?g|webp|gif)$',
                  caseSensitive: false,
                ).hasMatch(a),
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  void _start() {
    if (_started) return;
    _started = true;
    widget.onStart();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.night,
    body: SceneBackground(
      style: BgStyle.night,
      snow: true,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: context.s(28)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ArtIcon(Art.giftBox, size: context.s(150)),
                SizedBox(height: context.s(18)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    S.appName,
                    textAlign: TextAlign.center,
                    style: AppText.title(context.s(40), color: AppColors.gold),
                  ),
                ),
                SizedBox(height: context.s(28)),
                SizedBox(
                  height: context.s(110),
                  child: _ready
                      ? Center(
                          child: BounceButton(
                            label: '🎁 TOCA PARA COMENZAR',
                            color: AppColors.green,
                            fontSize: 30,
                            minWidth: 340,
                            onTap: _start,
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: SizedBox(
                                width: context.s(320),
                                height: context.s(16),
                                child: LinearProgressIndicator(
                                  value: _progress.clamp(0.0, 1.0),
                                  backgroundColor: Colors.white24,
                                  color: AppColors.gold,
                                ),
                              ),
                            ),
                            SizedBox(height: context.s(12)),
                            Text(
                              'Preparando la sorpresa… ${(_progress * 100).round()} %',
                              style: AppText.body(
                                context.s(22),
                                color: AppColors.warmWhite,
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
