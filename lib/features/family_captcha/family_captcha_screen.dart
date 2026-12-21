import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/art/art.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/responsive.dart';
import '../../core/widgets/animated_button.dart';
import '../../core/widgets/animated_dialogue.dart';
import '../../core/widgets/effects.dart';
import '../../core/widgets/scene_background.dart';
import '../adventure/adventure_controller.dart';
import 'captcha_controller.dart';
import 'family_photo_tile.dart';

enum _Phase { intro, play, feedback, win, secret }

class FamilyCaptchaScreen extends StatefulWidget {
  const FamilyCaptchaScreen({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<FamilyCaptchaScreen> createState() => _FamilyCaptchaScreenState();
}

class _FamilyCaptchaScreenState extends State<FamilyCaptchaScreen> {
  final CaptchaController _cap = CaptchaController();
  _Phase _phase = _Phase.intro;
  List<String> _feedback = const [];
  int _feedbackId = 0;
  bool _emptyToast = false;
  bool _secretReady = false;
  Timer? _timer;
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    _cap.addListener(_rebuild);
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _cap.removeListener(_rebuild);
    _cap.dispose();
    _timer?.cancel();
    _toastTimer?.cancel();
    super.dispose();
  }

  void _verify() {
    if (_phase != _Phase.play) return;
    _apply(_cap.verify());
  }

  void _apply(CaptchaResult r) {
    final a = AudioService.instance;
    switch (r) {
      case CaptchaResult.empty:
        a.sfx(Sfx.incorrect, volume: 0.6);
        setState(() => _emptyToast = true);
        _toastTimer?.cancel();
        _toastTimer = Timer(const Duration(milliseconds: 2400), () {
          if (mounted) setState(() => _emptyToast = false);
        });
      case CaptchaResult.correct:
        a.sfx(Sfx.victory);
        a.sfx(Sfx.confetti);
        setState(() => _phase = _Phase.win);
      default:
        a.sfx(Sfx.incorrect);
        _feedback = switch (r) {
          CaptchaResult.onlyAgustina => S.captchaAgustina,
          CaptchaResult.onlyMama => S.captchaMama,
          CaptchaResult.all => S.captchaAll,
          CaptchaResult.wrong => S.captchaWrong,
          _ => S.captchaIncomplete,
        };
        _feedbackId++;
        setState(() => _phase = _Phase.feedback);
    }
  }

  void _winDone() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      AudioService.instance.duck(0.35);
      AudioService.instance.sfx(Sfx.magic, volume: 0.7);
      setState(() => _phase = _Phase.secret);
    });
  }

  @override
  Widget build(BuildContext context) {
    final complicity = _phase == _Phase.secret;
    return SceneBackground(
      style: complicity ? BgStyle.magic : BgStyle.security,
      snow: complicity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_phase == _Phase.win) const Confetti(),
          if (_phase == _Phase.win) const FloatingArt(art: Art.star, count: 12),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.all(context.s(28)),
              child: switch (_phase) {
                _Phase.win => _centerNarrator(
                  S.captchaWin,
                  _winDone,
                  key: 'win',
                ),
                _Phase.secret => _secret(),
                _ => _main(),
              },
            ),
          ),
          if (_phase == _Phase.feedback) _feedbackOverlay(),
        ],
      ),
    );
  }

  Widget _centerNarrator(
    List<String> lines,
    VoidCallback onDone, {
    required String key,
    double size = 40,
  }) => Narrator(
    key: ValueKey(key),
    lines: lines,
    size: size,
    onDone: onDone,
    bold: true,
  );

  Widget _secret() => Column(
    children: [
      Expanded(
        child: Narrator(
          key: const ValueKey('secret'),
          lines: S.captchaSecret,
          size: 36,
          onDone: () => setState(() => _secretReady = true),
        ),
      ),
      SizedBox(
        height: context.s(120),
        child: _secretReady
            ? DelayedReveal(
                child: BounceButton(
                  label: S.keepSecret,
                  color: AppColors.magic,
                  fontSize: 30,
                  onTap: () =>
                      widget.controller.advance(AdventureStage.familyCaptcha),
                ),
              )
            : null,
      ),
    ],
  );

  Widget _main() {
    final play = _phase != _Phase.intro;
    if (!play) {
      // Intro: todo centrado, sin dejar media pantalla vacía.
      return Column(
        children: [
          Expanded(
            flex: 5,
            child: Narrator(
              key: const ValueKey('intro'),
              lines: S.captchaIntro,
              size: 40,
              holdAtEnd: true,
              onDone: () => setState(() => _phase = _Phase.play),
            ),
          ),
          const Expanded(
            flex: 5,
            child: Center(child: FittedBox(child: _SecurityEmblem())),
          ),
        ],
      );
    }
    if (context.isPortrait) {
      return Column(
        children: [
          SizedBox(height: context.s(24)),
          GlassPanel(
            child: Text(
              S.captchaQuestion,
              textAlign: TextAlign.center,
              style: AppText.body(context.s(28), weight: 800),
            ),
          ),
          if (_cap.hintVisible)
            Padding(
              padding: EdgeInsets.only(top: context.s(8)),
              child: _HintBanner(),
            ),
          SizedBox(height: context.s(8)),
          Expanded(child: _card()),
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: Column(
            children: [
              SizedBox(height: context.s(40)),
              Expanded(
                flex: 5,
                child: play
                    ? Center(
                        child: GlassPanel(
                          child: Text(
                            S.captchaQuestion,
                            textAlign: TextAlign.center,
                            style: AppText.body(context.s(30), weight: 800),
                          ),
                        ),
                      )
                    : Narrator(
                        key: const ValueKey('intro'),
                        lines: S.captchaIntro,
                        size: 36,
                        holdAtEnd: true,
                        onDone: () => setState(() => _phase = _Phase.play),
                      ),
              ),
              if (_cap.hintVisible)
                Padding(
                  padding: EdgeInsets.only(top: context.s(8)),
                  child: _HintBanner(),
                ),
              if (!context.isShort)
                const Expanded(
                  flex: 4,
                  child: Center(child: FittedBox(child: _SecurityEmblem())),
                )
              else
                const Spacer(flex: 1),
            ],
          ),
        ),
        SizedBox(width: context.s(28)),
        Expanded(flex: 6, child: play ? _card() : const SizedBox.shrink()),
      ],
    );
  }

  Widget _card() => LayoutBuilder(
    builder: (context, box) {
      final btnH = context.s(76) * 1.2;
      final gap = context.s(14);
      final toastH = context.s(34);
      final side = math
          .min(box.maxWidth, box.maxHeight - btnH - gap - toastH)
          .clamp(120.0, 900.0);
      final cell = context.s(8);
      final rows = (_cap.photos.length / 3).ceil();
      final tile = (side - 4 * cell) / 3;
      final gridH = tile * rows + (rows - 1) * cell + 2 * cell;
      return DelayedReveal(
        delay: const Duration(milliseconds: 150),
        guard: const Duration(milliseconds: 400),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: side,
              height: gridH,
              padding: EdgeInsets.all(cell),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(context.s(22)),
                border: Border.all(
                  color: AppColors.ice.withValues(alpha: 0.6),
                  width: 2,
                ),
              ),
              child: GridView.count(
                crossAxisCount: 3,
                mainAxisSpacing: cell,
                crossAxisSpacing: cell,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: [
                  for (final p in _cap.photos)
                    FamilyPhotoTile(
                      photo: p,
                      selected: _cap.selected.contains(p.id),
                      highlight:
                          _cap.assistActive &&
                          _cap.missingCorrect.contains(p.id),
                      onTap: () {
                        if (_phase != _Phase.play) return;
                        AudioService.instance.sfx(Sfx.select);
                        final r = _cap.tap(p.id);
                        if (r != null) _apply(r);
                      },
                    ),
                ],
              ),
            ),
            SizedBox(
              height: toastH,
              child: AnimatedOpacity(
                opacity: _emptyToast ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    S.captchaEmpty,
                    style: AppText.body(context.s(22), color: AppColors.gold),
                  ),
                ),
              ),
            ),
            BounceButton(
              label: S.verify,
              color: AppColors.green,
              minWidth: 320,
              onTap: _verify,
            ),
          ],
        ),
      );
    },
  );

  Widget _feedbackOverlay() => Positioned.fill(
    child: ColoredBox(
      color: Colors.black.withValues(alpha: 0.55),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(context.s(40)),
          child: _FeedbackBody(
            key: ValueKey(_feedbackId),
            lines: _feedback,
            onClose: () => setState(() => _phase = _Phase.play),
          ),
        ),
      ),
    ),
  );
}

class _FeedbackBody extends StatefulWidget {
  const _FeedbackBody({super.key, required this.lines, required this.onClose});
  final List<String> lines;
  final VoidCallback onClose;

  @override
  State<_FeedbackBody> createState() => _FeedbackBodyState();
}

class _FeedbackBodyState extends State<_FeedbackBody> {
  bool _done = false;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: Narrator(
          lines: widget.lines,
          size: 36,
          onDone: () => setState(() => _done = true),
        ),
      ),
      SizedBox(
        height: context.s(120),
        child: _done
            ? DelayedReveal(
                child: BounceButton(
                  label: S.captchaTryAgain,
                  color: AppColors.magic,
                  onTap: widget.onClose,
                ),
              )
            : null,
      ),
    ],
  );
}

class _HintBanner extends StatefulWidget {
  @override
  State<_HintBanner> createState() => _HintBannerState();
}

class _HintBannerState extends State<_HintBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: CurvedAnimation(parent: _c, curve: Curves.elasticOut),
    child: GlassPanel(
      color: AppColors.magic,
      padding: EdgeInsets.symmetric(
        horizontal: context.s(20),
        vertical: context.s(10),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final l in S.captchaHint)
            Text(
              l,
              textAlign: TextAlign.center,
              style: AppText.body(
                context.s(24),
                color: AppColors.gold,
                weight: 800,
              ),
            ),
        ],
      ),
    ),
  );
}

/// Escudo con candado y haz de escaneo.
class _SecurityEmblem extends StatefulWidget {
  const _SecurityEmblem();

  @override
  State<_SecurityEmblem> createState() => _SecurityEmblemState();
}

class _SecurityEmblemState extends State<_SecurityEmblem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) {
      const s = 220.0;
      final scan = (math.sin(_c.value * 2 * math.pi) + 1) / 2;
      return SizedBox(
        width: s,
        height: s,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.translate(
              offset: Offset(0, math.sin(_c.value * 2 * math.pi) * 5),
              child: const ArtIcon(Art.shield, size: s),
            ),
            Positioned(
              bottom: 22,
              child: Transform.rotate(
                angle: math.sin(_c.value * 4 * math.pi) * 0.06,
                child: const ArtIcon(Art.lock, size: 84),
              ),
            ),
            Positioned(
              top: 20 + scan * (s - 60),
              left: 20,
              right: 20,
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  color: AppColors.ice,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.ice.withValues(alpha: 0.9),
                      blurRadius: 14,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
