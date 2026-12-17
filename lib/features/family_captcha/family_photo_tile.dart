import 'package:flutter/material.dart';

import '../../core/constants/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/responsive.dart';
import 'family_photos_config.dart';

const _personColor = {
  Person.agustina: AppColors.pink,
  Person.osmany: Color(0xFF4AA8FF),
  Person.mama: AppColors.green,
  Person.famoso: AppColors.gold,
};
const _personName = {
  Person.agustina: 'Agustina',
  Person.osmany: 'Osmany',
  Person.mama: 'Mamá',
  Person.famoso: 'Famoso/a',
};

/// Foto con selección animada. Si el archivo no existe muestra un placeholder.
class FamilyPhotoTile extends StatefulWidget {
  const FamilyPhotoTile({
    super.key,
    required this.photo,
    required this.selected,
    required this.highlight,
    required this.onTap,
  });

  final FamilyPhoto photo;
  final bool selected;
  final bool highlight;
  final VoidCallback onTap;

  @override
  State<FamilyPhotoTile> createState() => _FamilyPhotoTileState();
}

class _FamilyPhotoTileState extends State<FamilyPhotoTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didUpdateWidget(FamilyPhotoTile old) {
    super.didUpdateWidget(old);
    if (widget.highlight && !_glow.isAnimating) {
      _glow.repeat(reverse: true);
    } else if (!widget.highlight && _glow.isAnimating) {
      _glow.stop();
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.highlight) _glow.repeat(reverse: true);
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.s(16);
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: widget.selected ? 0.93 : 1,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutBack,
        child: AnimatedBuilder(
          animation: _glow,
          builder: (_, child) {
            final g = widget.highlight && !widget.selected ? _glow.value : 0.0;
            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(r),
                border: Border.all(
                  color: widget.selected
                      ? AppColors.green
                      : Color.lerp(
                          Colors.white.withValues(alpha: 0.25),
                          AppColors.gold,
                          g,
                        )!,
                  width: widget.selected ? context.s(6) : context.s(3) + g * 3,
                ),
                boxShadow: [
                  if (g > 0)
                    BoxShadow(
                      color: AppColors.gold.withValues(alpha: 0.6 * g),
                      blurRadius: 18,
                      spreadRadius: 2,
                    ),
                ],
              ),
              child: child,
            );
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(r * 0.8),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _image(),
                if (widget.selected)
                  Positioned(
                    top: context.s(6),
                    right: context.s(6),
                    child: Container(
                      padding: EdgeInsets.all(context.s(3)),
                      decoration: const BoxDecoration(
                        color: AppColors.green,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: context.s(26),
                      ),
                    ),
                  ),
                if (widget.selected)
                  Container(color: AppColors.green.withValues(alpha: 0.18)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _image() {
    final ph = _Placeholder(people: widget.photo.people);
    if (DevConfig.simulateMissingAssets) return ph;
    return Image.asset(
      widget.photo.path,
      fit: BoxFit.cover,
      alignment: widget.photo.alignment,
      errorBuilder: (_, _, _) => ph,
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.people});
  final Set<Person> people;

  @override
  Widget build(BuildContext context) {
    final list = people.toList()..sort((a, b) => a.index.compareTo(b.index));
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3B3F8F), Color(0xFF241F5E)],
        ),
      ),
      padding: EdgeInsets.all(context.s(6)),
      child: LayoutBuilder(
        builder: (_, box) {
          final d = (box.maxWidth / list.length)
              .clamp(0, box.maxHeight * 0.62)
              .toDouble();
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final p in list)
                    _Avatar(size: d * 0.9, color: _personColor[p]!),
                ],
              ),
              SizedBox(height: context.s(4)),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    list.map((p) => _personName[p]!).join(' + '),
                    style: AppText.body(context.s(16), weight: 800),
                  ),
                ),
              ),
              Text(
                '(foto temporal)',
                style: AppText.body(
                  context.s(11),
                  color: Colors.white54,
                  weight: 600,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _AvatarPainter(color)),
  );
}

class _AvatarPainter extends CustomPainter {
  _AvatarPainter(this.color);
  final Color color;

  @override
  void paint(Canvas c, Size s) {
    final r = s.width / 2;
    final ctr = s.center(Offset.zero);
    c.drawCircle(ctr, r, Paint()..color = color);
    c.drawCircle(
      ctr,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.08
        ..color = Colors.white.withValues(alpha: 0.7),
    );
    final eye = Paint()..color = const Color(0xFF172750);
    c.drawCircle(ctr.translate(-r * 0.32, -r * 0.15), r * 0.1, eye);
    c.drawCircle(ctr.translate(r * 0.32, -r * 0.15), r * 0.1, eye);
    c.drawArc(
      Rect.fromCenter(
        center: ctr.translate(0, r * 0.1),
        width: r * 0.8,
        height: r * 0.6,
      ),
      0.3,
      2.5,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = r * 0.1
        ..color = const Color(0xFF172750),
    );
  }

  @override
  bool shouldRepaint(_AvatarPainter old) => old.color != color;
}
