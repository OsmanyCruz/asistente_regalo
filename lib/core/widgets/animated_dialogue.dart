import 'dart:async';

import '../platform/desktop.dart';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../constants/app_config.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/responsive.dart';

/// Panel translúcido con borde brillante.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding,
    this.radius = 28,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final r = context.s(radius);
    return Container(
      padding:
          padding ??
          EdgeInsets.symmetric(
            horizontal: context.s(28),
            vertical: context.s(18),
          ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r),
        color: (color ?? AppColors.night).withValues(alpha: 0.62),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.28),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Texto que aparece progresivamente, línea por línea.
/// Un toque completa la línea actual; otro toque pasa a la siguiente.
class Narrator extends StatefulWidget {
  const Narrator({
    super.key,
    required this.lines,
    this.onDone,
    this.onLine,
    this.size = 34,
    this.extraHold = const {},
    this.autoAdvance = false,
    this.panel = true,
    this.bold = false,
    this.merge = true,
    this.holdAtEnd = false,
  });

  /// Espera un toque tras la última línea antes de llamar a onDone.
  final bool holdAtEnd;

  /// Une líneas cortas consecutivas (<80 caracteres) como hace el narrador.
  static List<String> mergeLines(List<String> lines) {
    final out = <String>[];
    for (final l in lines) {
      if (out.isNotEmpty &&
          out.last.characters.length + l.characters.length < 80) {
        out[out.length - 1] = '${out.last} $l';
      } else {
        out.add(l);
      }
    }
    return out;
  }

  /// Une líneas cortas consecutivas en un solo cuadro (menos toques).
  final bool merge;

  final List<String> lines;
  final VoidCallback? onDone;
  final ValueChanged<int>? onLine;
  final double size;

  /// Milisegundos extra de pausa tras la línea [index].
  final Map<int, int> extraHold;
  final bool autoAdvance;
  final bool panel;
  final bool bold;

  @override
  State<Narrator> createState() => _NarratorState();
}

class _NarratorState extends State<Narrator> with TickerProviderStateMixin {
  late final AnimationController _type = AnimationController(vsync: this)
    ..addStatusListener(_typedStatus);
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );
  Timer? _hold;
  int _i = 0;
  bool _done = false;
  bool _fired = false;
  bool _inited = false;

  late List<String> _lines = _build();

  List<String> _build() =>
      (widget.merge ? Narrator.mergeLines(widget.lines) : widget.lines)
          .map(forDevice)
          .toList();

  @override
  void initState() {
    super.initState();
    _start(0);
    _inited = true;
  }

  @override
  void didUpdateWidget(Narrator old) {
    super.didUpdateWidget(old);
    if (!listEquals(old.lines, widget.lines)) {
      _lines = _build();
      _done = false;
      _fired = false;
      _start(0);
    }
  }

  @override
  void dispose() {
    _hold?.cancel();
    _type.dispose();
    _pop.dispose();
    super.dispose();
  }

  void _start(int i) {
    _hold?.cancel();
    _i = i;
    widget.onLine?.call(i);
    _pop.forward(from: 0);
    final n = _lines[i].characters.length;
    final ms = (n * 17 / DevConfig.dialogueSpeed).round().clamp(100, 6000);
    _type.duration = Duration(milliseconds: ms);
    _type.forward(from: 0);
    if (_inited) setState(() {});
  }

  void _typedStatus(AnimationStatus s) {
    if (s != AnimationStatus.completed || !mounted) return;
    final last = _i >= _lines.length - 1;
    if (last) {
      if (!_done) {
        _done = true;
        setState(() {});
        if (!widget.holdAtEnd) {
          _fired = true;
          widget.onDone?.call();
        }
      }
    } else if (widget.autoAdvance) {
      final n = _lines[_i].characters.length;
      final ms =
          ((450 + 24 * n + ((widget.extraHold[_i] ?? 0) * 0.6)) /
                  DevConfig.dialogueSpeed)
              .round();
      _hold = Timer(Duration(milliseconds: ms), _autoNext);
    }
    setState(() {});
  }

  void _autoNext() {
    if (AppPause.paused) {
      _hold = Timer(const Duration(milliseconds: 300), _autoNext);
      return;
    }
    _next();
  }

  void _next() {
    if (!mounted || _i >= _lines.length - 1) return;
    _start(_i + 1);
  }

  void _tap() {
    if (_type.isAnimating) {
      _type.value = 1;
    } else if (_type.isCompleted && _i < _lines.length - 1) {
      _hold?.cancel();
      _next();
    } else if (widget.holdAtEnd && _done && !_fired) {
      _fired = true;
      setState(() {});
      widget.onDone?.call();
    }
  }

  static String _hidden(String s) {
    final b = StringBuffer();
    for (final g in s.characters) {
      b.write(g.runes.first > 0x2190 ? '　' : g);
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final fs = context.s(widget.size);
    final style = AppText.body(
      fs,
      weight: widget.bold ? 900 : 800,
      shadow: true,
    );
    final line = _lines[_i];
    final chars = line.characters;
    final waiting =
        _type.isCompleted &&
        (_i < _lines.length - 1 || (widget.holdAtEnd && _done && !_fired));

    Widget text = AnimatedBuilder(
      animation: _type,
      builder: (context, _) {
        final n = (chars.length * _type.value).ceil().clamp(0, chars.length);
        final shown = chars.take(n).toString();
        final rest = _hidden(chars.skip(n).toString());
        return Text.rich(
          TextSpan(
            children: [
              TextSpan(text: shown),
              TextSpan(
                text: rest,
                style: const TextStyle(color: Colors.transparent),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          style: style,
        );
      },
    );

    text = ScaleTransition(
      scale: CurvedAnimation(
        parent: _pop,
        curve: Curves.elasticOut,
      ).drive(Tween(begin: 0.92, end: 1.0)),
      child: FadeTransition(
        opacity: CurvedAnimation(parent: _pop, curve: const Interval(0, 0.5)),
        child: text,
      ),
    );

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        text,
        SizedBox(height: fs * 0.6),
        SizedBox(
          height: fs * 1.6,
          child: waiting ? _TapHint(size: fs * 0.55) : null,
        ),
      ],
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      child: LayoutBuilder(
        builder: (context, box) => Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth),
              child: widget.panel
                  ? GlassPanel(child: content)
                  : Padding(
                      padding: EdgeInsets.all(context.s(8)),
                      child: content,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TapHint extends StatefulWidget {
  const _TapHint({required this.size});
  final double size;

  @override
  State<_TapHint> createState() => _TapHintState();
}

class _TapHintState extends State<_TapHint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) {
      final t = Curves.easeInOut.transform(_c.value);
      return Transform.scale(
        scale: 1 + 0.07 * t,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: widget.size * 1.1,
              vertical: widget.size * 0.28,
            ),
            decoration: BoxDecoration(
              color: AppColors.gold,
              borderRadius: BorderRadius.circular(40),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.35 + 0.4 * t),
                  blurRadius: 8 + 14 * t,
                  spreadRadius: 1 + 3 * t,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'TOCA PARA SEGUIR',
                  maxLines: 1,
                  style: AppText.title(
                    widget.size * 1.05,
                    color: const Color(0xFF3A2500),
                    weight: 700,
                  ),
                ),
                SizedBox(width: widget.size * 0.3),
                Transform.translate(
                  offset: Offset(widget.size * 0.25 * t, 0),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: const Color(0xFF3A2500),
                    size: widget.size * 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Aparece con retraso. Ignora toques hasta que está listo, para que el mismo
/// toque que terminó un texto nunca seleccione una respuesta recién aparecida.
class DelayedReveal extends StatefulWidget {
  const DelayedReveal({
    super.key,
    required this.child,
    this.delay = const Duration(milliseconds: 150),
    this.guard = const Duration(milliseconds: 450),
  });

  final Widget child;
  final Duration delay;
  final Duration guard;

  @override
  State<DelayedReveal> createState() => _DelayedRevealState();
}

class _DelayedRevealState extends State<DelayedReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  Timer? _t1;
  Timer? _t2;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _t1 = Timer(widget.delay, () {
      if (mounted) _c.forward();
    });
    _t2 = Timer(widget.delay + widget.guard, () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    _t1?.cancel();
    _t2?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !_ready,
    child: FadeTransition(
      opacity: CurvedAnimation(parent: _c, curve: Curves.easeOut),
      child: ScaleTransition(
        scale: CurvedAnimation(
          parent: _c,
          curve: Curves.elasticOut,
        ).drive(Tween(begin: 0.8, end: 1.0)),
        child: widget.child,
      ),
    ),
  );
}
