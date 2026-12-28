import 'dart:math' as math;

import 'package:leafia/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Thematic botanical motif drawn around the central icon of [BotanicalEmptyMedallion].
enum BotanicalMedallionMotif {
  /// Sun-arc and twin leaves for the Today conservatory empty state.
  conservatory,

  /// Terracotta rim and sprout leaves for My Plants empty collection.
  pottedJungle,

  /// Water droplet and rooting node accents for the Propagation Station.
  propagation,

  /// Layered soil/mineral ring for Soil Mixes & Fertilizers.
  apothecary,
}

/// Layered botanical vector medallion for empty states across Leafia.
///
/// Combines a painted botanical halo (leaf buds, sun/water accents, and soft
/// sage ring) with a crisp elevated center disc, honoring reduced-motion
/// preferences automatically.
class BotanicalEmptyMedallion extends StatelessWidget {
  const BotanicalEmptyMedallion({
    super.key,
    required this.icon,
    this.motif = BotanicalMedallionMotif.conservatory,
    this.size = 72,
  });

  final IconData icon;
  final BotanicalMedallionMotif motif;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final innerSize = size * 0.68;

    final accentColor = switch (motif) {
      BotanicalMedallionMotif.conservatory => palette.sunAmber,
      BotanicalMedallionMotif.pottedJungle => palette.terracottaClay,
      BotanicalMedallionMotif.propagation => palette.waterBlue,
      BotanicalMedallionMotif.apothecary => palette.forestGreen,
    };

    final medallion = SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _MedallionHaloPainter(
                motif: motif,
                haloColor: palette.sageTint,
                ringColor: palette.sageBorder,
                leafColor: palette.forestGreen,
                accentColor: accentColor,
              ),
            ),
          ),
          Container(
            width: innerSize,
            height: innerSize,
            decoration: BoxDecoration(
              color: palette.surfaceCard,
              shape: BoxShape.circle,
              border: Border.all(color: palette.sageBorder),
              boxShadow: palette.subtleShadow,
            ),
            child: Icon(
              icon,
              size: innerSize * 0.5,
              color: palette.forestGreen,
            ),
          ),
        ],
      ),
    );

    if (disableAnimations) {
      return ExcludeSemantics(child: medallion);
    }

    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 280),
        curve: LeafiaMotion.waterFillCurve,
        builder: (context, t, child) {
          return Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: 0.92 + (0.08 * t),
              child: child,
            ),
          );
        },
        child: medallion,
      ),
    );
  }
}

class _MedallionHaloPainter extends CustomPainter {
  const _MedallionHaloPainter({
    required this.motif,
    required this.haloColor,
    required this.ringColor,
    required this.leafColor,
    required this.accentColor,
  });

  final BotanicalMedallionMotif motif;
  final Color haloColor;
  final Color ringColor;
  final Color leafColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = math.min(size.width, size.height) / 2;

    // Warm botanical sage wash halo
    final haloPaint = Paint()
      ..color = haloColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, outerR * 0.92, haloPaint);

    // Delicate dashed botanical orbit ring
    final ringPaint = Paint()
      ..color = ringColor.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;

    const segments = 12;
    final orbitR = outerR * 0.94;
    for (var i = 0; i < segments; i++) {
      final startAngle = (i / segments) * math.pi * 2;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: orbitR),
        startAngle,
        (math.pi * 2 / segments) * 0.45,
        false,
        ringPaint,
      );
    }

    // Small sprouting leaf bud on upper-left rim
    canvas.save();
    canvas.translate(center.dx - orbitR * 0.74, center.dy - orbitR * 0.58);
    canvas.rotate(-0.55);
    final leafPath = Path()
      ..moveTo(0, 4.5)
      ..quadraticBezierTo(-3.5, -1.5, 0, -5.5)
      ..quadraticBezierTo(3.5, -1.5, 0, 4.5)
      ..close();
    canvas.drawPath(
      leafPath,
      Paint()
        ..color = leafColor.withValues(alpha: 0.85)
        ..style = PaintingStyle.fill,
    );
    canvas.restore();

    // Motif-specific accent on upper-right / lower-right rim
    final accentPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;

    switch (motif) {
      case BotanicalMedallionMotif.conservatory:
        canvas.drawCircle(
          Offset(center.dx + orbitR * 0.74, center.dy - orbitR * 0.56),
          3.2,
          accentPaint,
        );
      case BotanicalMedallionMotif.propagation:
        canvas.save();
        canvas.translate(center.dx + orbitR * 0.76, center.dy - orbitR * 0.52);
        final drop = Path()
          ..moveTo(0, -4.5)
          ..quadraticBezierTo(3.6, 0.5, 0, 4.0)
          ..quadraticBezierTo(-3.6, 0.5, 0, -4.5)
          ..close();
        canvas.drawPath(drop, accentPaint);
        canvas.restore();
      case BotanicalMedallionMotif.pottedJungle:
      case BotanicalMedallionMotif.apothecary:
        canvas.save();
        canvas.translate(center.dx + orbitR * 0.74, center.dy + orbitR * 0.56);
        canvas.rotate(0.65);
        final bud = Path()
          ..moveTo(0, 4.0)
          ..quadraticBezierTo(-3.0, -1.0, 0, -4.8)
          ..quadraticBezierTo(3.0, -1.0, 0, 4.0)
          ..close();
        canvas.drawPath(bud, accentPaint);
        canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _MedallionHaloPainter oldDelegate) {
    return oldDelegate.motif != motif ||
        oldDelegate.haloColor != haloColor ||
        oldDelegate.ringColor != ringColor ||
        oldDelegate.leafColor != leafColor ||
        oldDelegate.accentColor != accentColor;
  }
}
