import 'package:leafia/app/theme.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:material_ui/material_ui.dart';

/// Visual mood states for [PlantMoodAvatar] (matches future Rive state machine inputs).
enum PlantMood { thriving, thirsty, fed, quarantined }

/// Maps a persisted [PlantStatus] into a [PlantMood].
PlantMood plantMoodFromStatus(PlantStatus status) {
  return switch (status) {
    PlantStatus.thriving => PlantMood.thriving,
    PlantStatus.thirsty || PlantStatus.needsAttention => PlantMood.thirsty,
    PlantStatus.quarantined => PlantMood.quarantined,
    PlantStatus.dormant => PlantMood.fed,
  };
}

/// Animated botanical leaf mood badge with a `.riv` asset hook for future Rive art.
class PlantMoodAvatar extends StatelessWidget {
  const PlantMoodAvatar({
    super.key,
    required this.mood,
    this.size = 24,
    this.riveAssetPath,
    this.showBorder = true,
  });

  final PlantMood mood;
  final double size;

  /// Reserved path for optional Rive state-machine asset; falls back to vector leaf.
  final String? riveAssetPath;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final (bgColor, leafColor, semanticLabel) = switch (mood) {
      PlantMood.thriving => (
        palette.sageTint,
        palette.forestGreen,
        'Thriving plant mood',
      ),
      PlantMood.thirsty => (
        palette.terracottaTint,
        palette.terracottaClay,
        'Thirsty plant mood',
      ),
      PlantMood.fed => (
        palette.waterTint,
        palette.waterBlueDeep,
        'Fed plant mood',
      ),
      PlantMood.quarantined => (
        palette.surfaceCard,
        palette.sunAmber,
        'Quarantined plant mood',
      ),
    };

    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: showBorder
            ? Border.all(
                color: mood == PlantMood.quarantined
                    ? palette.sunAmber
                    : palette.surfaceCard,
                width: 2,
              )
            : null,
        boxShadow: palette.avatarShadow,
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.58, size * 0.58),
          painter: _LeafMoodPainter(
            mood: mood,
            color: leafColor,
            veinColor: palette.surfaceCard,
          ),
        ),
      ),
    );

    return Semantics(
      label: semanticLabel,
      child: disableAnimations
          ? badge
          : TweenAnimationBuilder<double>(
              key: ValueKey(mood),
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 240),
              curve: LeafiaMotion.waterFillCurve,
              builder: (context, t, child) {
                final scale = 0.88 + (0.12 * t);
                final tilt = (1.0 - t) * -0.08;
                return Transform.rotate(
                  angle: tilt,
                  child: Transform.scale(scale: scale, child: child),
                );
              },
              child: badge,
            ),
    );
  }
}

class _LeafMoodPainter extends CustomPainter {
  const _LeafMoodPainter({
    required this.mood,
    required this.color,
    required this.veinColor,
  });

  final PlantMood mood;
  final Color color;
  final Color veinColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final veinPaint = Paint()
      ..color = veinColor.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;

    final path = Path();
    if (mood == PlantMood.thirsty) {
      // Gently drooping leaf silhouette with curved midrib & hollow droplet cue
      path
        ..moveTo(w * 0.16, h * 0.28)
        ..quadraticBezierTo(w * 0.78, h * 0.06, w * 0.86, h * 0.72)
        ..quadraticBezierTo(w * 0.32, h * 0.76, w * 0.16, h * 0.28)
        ..close();
      canvas.drawPath(path, fillPaint);

      final midrib = Path()
        ..moveTo(w * 0.26, h * 0.34)
        ..quadraticBezierTo(w * 0.54, h * 0.42, w * 0.74, h * 0.64);
      canvas.drawPath(midrib, veinPaint);

      canvas.drawCircle(
        Offset(w * 0.84, h * 0.88),
        w * 0.075,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    } else if (mood == PlantMood.quarantined) {
      // Shielded / alert leaf contour
      path
        ..moveTo(w * 0.5, h * 0.08)
        ..quadraticBezierTo(w * 0.94, h * 0.35, w * 0.5, h * 0.92)
        ..quadraticBezierTo(w * 0.06, h * 0.35, w * 0.5, h * 0.08)
        ..close();
      canvas.drawPath(path, fillPaint);
      canvas.drawLine(
        Offset(w * 0.5, h * 0.28),
        Offset(w * 0.5, h * 0.56),
        veinPaint,
      );
      canvas.drawCircle(
        Offset(w * 0.5, h * 0.7),
        0.95,
        Paint()..color = veinColor,
      );
    } else if (mood == PlantMood.fed) {
      // Upright nourished leaf with curved midrib & nutrient dew accent
      path
        ..moveTo(w * 0.16, h * 0.86)
        ..quadraticBezierTo(w * 0.14, h * 0.18, w * 0.86, h * 0.14)
        ..quadraticBezierTo(w * 0.82, h * 0.82, w * 0.16, h * 0.86)
        ..close();
      canvas.drawPath(path, fillPaint);

      final midrib = Path()
        ..moveTo(w * 0.25, h * 0.76)
        ..quadraticBezierTo(w * 0.48, h * 0.48, w * 0.73, h * 0.27);
      canvas.drawPath(midrib, veinPaint);

      canvas.drawCircle(
        Offset(w * 0.24, h * 0.22),
        w * 0.085,
        Paint()..color = color.withValues(alpha: 0.85),
      );
    } else {
      // Thriving two-leaf sprout: tender secondary bud + perky primary leaf
      final bud = Path()
        ..moveTo(w * 0.22, h * 0.82)
        ..quadraticBezierTo(w * 0.04, h * 0.46, w * 0.32, h * 0.24)
        ..quadraticBezierTo(w * 0.44, h * 0.54, w * 0.22, h * 0.82)
        ..close();
      canvas.drawPath(
        bud,
        Paint()
          ..color = color.withValues(alpha: 0.72)
          ..style = PaintingStyle.fill,
      );

      path
        ..moveTo(w * 0.22, h * 0.86)
        ..quadraticBezierTo(w * 0.24, h * 0.20, w * 0.90, h * 0.14)
        ..quadraticBezierTo(w * 0.86, h * 0.82, w * 0.22, h * 0.86)
        ..close();
      canvas.drawPath(path, fillPaint);

      final midrib = Path()
        ..moveTo(w * 0.30, h * 0.77)
        ..quadraticBezierTo(w * 0.55, h * 0.48, w * 0.78, h * 0.26);
      canvas.drawPath(midrib, veinPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LeafMoodPainter oldDelegate) {
    return oldDelegate.mood != mood ||
        oldDelegate.color != color ||
        oldDelegate.veinColor != veinColor;
  }
}
