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
    final (bgColor, leafColor, semanticLabel) = switch (mood) {
      PlantMood.thriving => (
        LeafiaColors.sageTint,
        LeafiaColors.forestGreen,
        'Thriving plant mood',
      ),
      PlantMood.thirsty => (
        LeafiaColors.terracottaTint,
        LeafiaColors.terracottaClay,
        'Thirsty plant mood',
      ),
      PlantMood.fed => (
        LeafiaColors.waterTint,
        LeafiaColors.waterBlueDeep,
        'Fed plant mood',
      ),
      PlantMood.quarantined => (
        LeafiaColors.surfaceCard,
        LeafiaColors.sunAmber,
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
                    ? LeafiaColors.sunAmber
                    : LeafiaColors.surfaceCard,
                width: 2,
              )
            : null,
        boxShadow: const [
          BoxShadow(
            color: Color(0x141B1C19),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.58, size * 0.58),
          painter: _LeafMoodPainter(mood: mood, color: leafColor),
        ),
      ),
    );

    return Semantics(
      label: semanticLabel,
      child: disableAnimations
          ? badge
          : TweenAnimationBuilder<double>(
              key: ValueKey(mood),
              tween: Tween<double>(begin: 0.84, end: 1.0),
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) {
                return Transform.scale(scale: scale, child: child);
              },
              child: badge,
            ),
    );
  }
}

class _LeafMoodPainter extends CustomPainter {
  const _LeafMoodPainter({required this.mood, required this.color});

  final PlantMood mood;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final veinPaint = Paint()
      ..color = LeafiaColors.surfaceCard.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;

    final path = Path();
    if (mood == PlantMood.thirsty) {
      // Gently drooping leaf silhouette
      path
        ..moveTo(w * 0.2, h * 0.25)
        ..quadraticBezierTo(w * 0.85, h * 0.05, w * 0.88, h * 0.8)
        ..quadraticBezierTo(w * 0.3, h * 0.75, w * 0.2, h * 0.25)
        ..close();
      canvas.drawPath(path, fillPaint);
      canvas.drawLine(
        Offset(w * 0.28, h * 0.34),
        Offset(w * 0.72, h * 0.68),
        veinPaint,
      );
    } else if (mood == PlantMood.quarantined) {
      // Shielded / alert leaf dot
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
        0.9,
        Paint()..color = LeafiaColors.surfaceCard,
      );
    } else {
      // Perky upright botanical leaf (thriving / fed)
      path
        ..moveTo(w * 0.14, h * 0.86)
        ..quadraticBezierTo(w * 0.12, h * 0.18, w * 0.88, h * 0.12)
        ..quadraticBezierTo(w * 0.82, h * 0.82, w * 0.14, h * 0.86)
        ..close();
      canvas.drawPath(path, fillPaint);
      canvas.drawLine(
        Offset(w * 0.24, h * 0.76),
        Offset(w * 0.74, h * 0.26),
        veinPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LeafMoodPainter oldDelegate) {
    return oldDelegate.mood != mood || oldDelegate.color != color;
  }
}
