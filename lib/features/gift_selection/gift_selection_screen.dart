import 'dart:async';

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
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/effects.dart';
import '../../core/widgets/scene_background.dart';
import '../adventure/adventure_controller.dart';
import 'runaway_button.dart';

enum _Phase {
  intro,
  question,
  momChoice,
  momCall,
  momReply,
  osmanyChoice,
  osmanyWait,
  osmanyReject,
  win,
}

class GiftSelectionScreen extends StatefulWidget {
  const GiftSelectionScreen({super.key, required this.controller});
  final AdventureController controller;

  @override
  State<GiftSelectionScreen> createState() => _GiftSelectionScreenState();
}

class _GiftSelectionScreenState extends State<GiftSelectionScreen> {
  final RunawayLogic _logic = RunawayLogic();
  _Phase _phase = _Phase.intro;
  String? _message;
  int _msgKey = 0;
  bool _retryReady = false;
  final List<Timer> _timers = [];

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    AudioService.instance.stopLoop();
    super.dispose();
  }

  void _after(int ms, VoidCallback f) {
    _timers.add(
      Timer(Duration(milliseconds: ms), () {
        if (mounted) f();
      }),
    );
  }

  void _go(_Phase p) => setState(() {
    _phase = p;
    _retryReady = false;
  });

  void _onMom() {
    if (_phase != _Phase.question) return;
    _message = null;
    _go(_Phase.momChoice);
  }

  void _onOsmany() {
    if (_phase != _Phase.question) return;
    _message = null;
    _go(_Phase.osmanyChoice);
  }

  void _onMe() {
    if (_phase != _Phase.question) return;
    _message = null;
    AudioService.instance.sfx(Sfx.correct);
    _go(_Phase.win);
  }

  void _escape(int i) => setState(() {
    _message = S.runawayMessages[i.clamp(0, S.runawayMessages.length - 1)];
    _msgKey++;
  });

  List<String> get _topLines => switch (_phase) {
    _Phase.intro => [...S.giftIntro, S.giftQuestion],
    _Phase.question => [S.giftQuestion],
    _Phase.momChoice => S.momChoice,
    _Phase.momCall => [S.calling],
    _Phase.momReply => S.momReply,
    _Phase.osmanyChoice => S.osmanyChoice,
    _Phase.osmanyWait => S.osmanyChoice,
    _Phase.osmanyReject => S.osmanyReject,
    _Phase.win => S.giftWin,
  };

  void _topDone() {
    switch (_phase) {
      case _Phase.intro:
        _go(_Phase.question);
      case _Phase.momChoice:
        _go(_Phase.momCall);
        AudioService.instance.sfx(Sfx.phone);
        _after(2200, () => _go(_Phase.momReply));
      case _Phase.momReply || _Phase.osmanyReject:
        setState(() => _retryReady = true);
      case _Phase.osmanyChoice:
        _go(_Phase.osmanyWait);
        _after(2100, () {
          AudioService.instance.sfx(Sfx.incorrect);
          _go(_Phase.osmanyReject);
        });
      case _Phase.win:
        setState(() => _retryReady = true);
      default:
        break;
    }
  }

  Widget _bottom(BuildContext context) {
    switch (_phase) {
      case _Phase.question:
        return Column(
          children: [
            SizedBox(
              height: context.s(44),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (c, a) => ScaleTransition(
                  scale: a,
                  child: FadeTransition(opacity: a, child: c),
                ),
                child: _message == null
                    ? const SizedBox.shrink()
                    : Text(
                        _message!,
                        key: ValueKey(_msgKey),
                        style: AppText.title(
                          context.s(28),
                          color: AppColors.gold,
                        ),
                      ),
              ),
            ),
            Expanded(
              child: DelayedReveal(
                delay: const Duration(milliseconds: 100),
                guard: const Duration(milliseconds: 600),
                child: RunawayArena(
                  logic: _logic,
                  onMe: _onMe,
                  onMom: _onMom,
                  onOsmany: _onOsmany,
                  onEscape: _escape,
                ),
              ),
            ),
          ],
        );
      case _Phase.momCall:
        return const Center(child: PhoneRinging(size: 170));
      case _Phase.osmanyWait:
        return const Center(child: LoadingDots(size: 24));
      case _Phase.momReply || _Phase.osmanyReject:
        return Center(
          child: _retryReady
              ? DelayedReveal(
                  child: BounceButton(
                    label: S.retry,
                    color: AppColors.red,
                    onTap: () => _go(_Phase.question),
                  ),
                )
              : null,
        );
      case _Phase.win:
        return Center(
          child: _retryReady
              ? DelayedReveal(
                  child: BounceButton(
                    label: S.giftWinButton,
                    color: AppColors.red,
                    fontSize: 32,
                    height: 88,
                    onTap: () =>
                        widget.controller.advance(AdventureStage.giftSelection),
                  ),
                )
              : null,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pad = context.s(28);
    return SceneBackground(
      style: BgStyle.night,
      lights: true,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_phase == _Phase.osmanyReject) const FloatingArt(art: Art.heart),
          if (_phase == _Phase.win) const Confetti(),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(pad, pad * 1.6, pad, pad),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Center(
                      child: FittedBox(
                        child: JumpingGift(
                          size: 320,
                          celebrate: _phase == _Phase.win,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: pad),
                  Expanded(
                    flex: 6,
                    child: Column(
                      children: [
                        Expanded(
                          flex: 4,
                          child: Narrator(
                            key: ValueKey(
                              _phase == _Phase.osmanyWait
                                  ? _Phase.osmanyChoice
                                  : _phase,
                            ),
                            lines: _topLines,
                            size: _phase == _Phase.question ? 36 : 32,
                            extraHold: _phase == _Phase.win
                                ? const {2: 1200}
                                : const {},
                            onDone: _topDone,
                          ),
                        ),
                        SizedBox(height: pad * 0.5),
                        Expanded(flex: 6, child: _bottom(context)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
