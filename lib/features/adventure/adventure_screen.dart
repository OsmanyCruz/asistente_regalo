import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_config.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/audio_service.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/responsive.dart';
import '../../core/widgets/common_widgets.dart';
import '../debug/debug_panel.dart';
import '../family_captcha/family_captcha_screen.dart';
import '../family_missions/family_missions_screen.dart';
import '../family_missions/screens/santa_letter_screen.dart';
import '../finale/finale_screen.dart';
import '../gift_selection/gift_selection_screen.dart';
import '../lie_detector/identity_screen.dart';
import '../lie_detector/mom_detector_screen.dart';
import '../nutella_game/challenge_screen.dart';
import '../nutella_game/nutella_game_screen.dart';
import 'adventure_controller.dart';

/// Contenedor de toda la experiencia: escena actual, audio, retroceso y ciclo de vida.
class AdventureScreen extends StatefulWidget {
  const AdventureScreen({super.key, this.controller});
  final AdventureController? controller;

  @override
  State<AdventureScreen> createState() => _AdventureScreenState();
}

class _AdventureScreenState extends State<AdventureScreen>
    with WidgetsBindingObserver {
  late final AdventureController _c =
      widget.controller ?? AdventureController();
  DateTime? _lastBack;
  bool _toast = false;
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _c.addListener(_onChange);
    _music();
    unawaited(AudioService.instance.warmUp());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _c.removeListener(_onChange);
    _toastTimer?.cancel();
    if (widget.controller == null) _c.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AppPause.paused = false;
      AudioService.instance.resumeAll();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      AppPause.paused = true;
      AudioService.instance.pauseAll();
    }
  }

  void _onChange() {
    _music();
    if (mounted) setState(() {});
  }

  void _music() {
    final a = AudioService.instance;
    switch (_c.stage) {
      case AdventureStage.giftSelection:
        a.playMusic(Music.intro);
      case AdventureStage.familyCaptcha:
        a.playMusic(Music.investigation);
      case AdventureStage.gameChallenge:
        a.playMusic(Music.investigation);
      case AdventureStage.fingerprintScanner:
      case AdventureStage.momDetector:
      case AdventureStage.giftLocation:
      case AdventureStage.finalLocation:
        a.playMusic(Music.scanner);
      case AdventureStage.santaLetter:
      case AdventureStage.familyMissions:
        a.playMusic(Music.finale);
      case AdventureStage.gameIntroduction:
      case AdventureStage.gamePlaying:
      case AdventureStage.gameResult:
        // La pantalla del juego controla su propia música (arcade / épica).
        break;
      case AdventureStage.emotionalMessage:
      case AdventureStage.christmasEnding:
        a.playMusic(Music.finale);
    }
    if (_c.stage != AdventureStage.familyCaptcha) {
      a.duck(1);
    }
  }

  void _onBack(bool didPop, Object? _) {
    if (didPop) return;
    final now = DateTime.now();
    if (_lastBack != null &&
        now.difference(_lastBack!) < const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    setState(() => _toast = true);
    _toastTimer?.cancel();
    _toastTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _toast = false);
    });
  }

  Widget _scene(AdventureStage s) => switch (s) {
    AdventureStage.giftSelection => GiftSelectionScreen(controller: _c),
    AdventureStage.familyCaptcha => FamilyCaptchaScreen(controller: _c),
    AdventureStage.gameChallenge => ChallengeScreen(controller: _c),
    AdventureStage.fingerprintScanner => IdentityScreen(controller: _c),
    AdventureStage.momDetector => MomDetectorScreen(controller: _c),
    AdventureStage.santaLetter => SantaLetterScreen(controller: _c),
    AdventureStage.familyMissions => FamilyMissionsScreen(controller: _c),
    AdventureStage.gameIntroduction ||
    AdventureStage.gamePlaying ||
    AdventureStage.gameResult => NutellaGameScreen(controller: _c),
    _ => FinaleScreen(controller: _c),
  };

  @override
  Widget build(BuildContext context) {
    final key = ValueKey('${_c.session}-${sceneKeyFor(_c.stage)}');
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: _onBack,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Listener(
          behavior: HitTestBehavior.translucent,
          // Si la pantalla recibe toques, la app está activa: nunca se queda "en pausa".
          onPointerDown: (_) {
            AudioService.instance.onUserGesture();
            if (AppPause.paused) {
              AppPause.paused = false;
              AudioService.instance.resumeAll();
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedSwitcher(
                duration: DevConfig.dur(550),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(
                    scale: Tween(begin: 1.06, end: 1.0).animate(anim),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(key: key, child: _scene(_c.stage)),
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: EdgeInsets.all(context.s(10)),
                    child: const SoundToggle(),
                  ),
                ),
              ),
              if (!kDebugMode)
                SafeArea(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: EdgeInsets.all(context.s(10)),
                      child: const RefreshButton(),
                    ),
                  ),
                ),
              if (kDebugMode)
                SafeArea(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: EdgeInsets.all(context.s(10)),
                      child: DebugButton(controller: _c),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: context.s(24),
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: _toast ? 1 : 0,
                    duration: const Duration(milliseconds: 250),
                    child: Center(
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.s(22),
                          vertical: context.s(10),
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          S.exitHint,
                          style: AppText.body(context.s(20)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
