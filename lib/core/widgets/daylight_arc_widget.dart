import 'dart:math' as math;

import 'package:leafia/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Computes the normalized solar progress across daylight (`0.0` at sunrise,
/// `1.0` at sunset), clamped safely to `[0.0, 1.0]`.
double computeSolarFraction({
  required DateTime now,
  required DateTime sunrise,
  required DateTime sunset,
}) {
  final totalSeconds = sunset.difference(sunrise).inSeconds;
  if (totalSeconds <= 0) return 0.0;
  final elapsedSeconds = now.difference(sunrise).inSeconds;
  return (elapsedSeconds / totalSeconds).clamp(0.0, 1.0);
}

/// Formats a time concisely as `h:mm` (12-hour clock without AM/PM) matching Stitch.
String formatCompactSunTime(DateTime time) {
  final hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour12:$minute';
}

/// Floating sunrise-to-sunset daylight progress arc rendered directly on the cream canvas.
class DaylightArcWidget extends StatelessWidget {
  const DaylightArcWidget({
    super.key,
    required this.now,
    required this.sunrise,
    required this.sunset,
    this.arcWidth = 56,
    this.arcHeight = 24,
  });

  final DateTime now;
  final DateTime sunrise;
  final DateTime sunset;
  final double arcWidth;
  final double arcHeight;

  @override
  Widget build(BuildContext context) {
    final targetFraction = computeSolarFraction(
      now: now,
      sunrise: sunrise,
      sunset: sunset,
    );
    final sunriseLabel = formatCompactSunTime(sunrise);
    final sunsetLabel = formatCompactSunTime(sunset);
    final pct = (targetFraction * 100).round();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final palette = context.leafia;
    final timeStyle = LeafiaTypography.tabular(
      LeafiaTypography.bodySm,
    ).copyWith(color: palette.textMuted);

    return Semantics(
      label:
          'Daylight progress: sunrise $sunriseLabel, sunset $sunsetLabel, $pct percent of day',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SunHorizonIcon(isSunrise: true, color: palette.textMuted),
          const SizedBox(width: 2),
          Text(sunriseLabel, style: timeStyle),
          const SizedBox(width: LeafiaSpacing.gutterXs),
          if (disableAnimations)
            CustomPaint(
              size: Size(arcWidth, arcHeight),
              painter: _DaylightArcPainter(
                progress: targetFraction,
                trackColor: palette.outlineSubtle,
                sunColor: palette.sunAmber,
              ),
            )
          else
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: targetFraction),
              duration: const Duration(milliseconds: 600),
              curve: LeafiaMotion.waterFillCurve,
              builder: (context, animatedFraction, _) {
                return CustomPaint(
                  size: Size(arcWidth, arcHeight),
                  painter: _DaylightArcPainter(
                    progress: animatedFraction,
                    trackColor: palette.outlineSubtle,
                    sunColor: palette.sunAmber,
                  ),
                );
              },
            ),
          const SizedBox(width: LeafiaSpacing.gutterXs),
          Text(sunsetLabel, style: timeStyle),
          const SizedBox(width: 2),
          _SunHorizonIcon(isSunrise: false, color: palette.textMuted),
        ],
      ),
    );
  }
}

class _DaylightArcPainter extends CustomPainter {
  const _DaylightArcPainter({
    required this.progress,
    required this.trackColor,
    required this.sunColor,
  });

  final double progress;
  final Color trackColor;
  final Color sunColor;

  @override
  void paint(Canvas canvas, Size size) {
    final baselineY = size.height - 4;
    final start = Offset(3, baselineY);
    final end = Offset(size.width - 3, baselineY);
    final control = Offset(size.width / 2, -2);

    // Horizon line
    final horizonPaint = Paint()
      ..color = trackColor
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(1, baselineY),
      Offset(size.width - 1, baselineY),
      horizonPaint,
    );

    // Dotted full arc
    final fullPath = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);

    final dottedPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round;

    final metrics = fullPath.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    const dashLen = 2.5;
    const gapLen = 2.5;
    var distance = 0.0;
    while (distance < metric.length) {
      final next = math.min(distance + dashLen, metric.length);
      canvas.drawPath(metric.extractPath(distance, next), dottedPaint);
      distance += dashLen + gapLen;
    }

    // Elapsed solid amber arc
    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0) {
      final elapsedPaint = Paint()
        ..color = sunColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(
        metric.extractPath(0, metric.length * clamped),
        elapsedPaint,
      );
    }

    // Glowing amber sun orb at quadratic Bezier point B(t)
    final sunPos = _quadraticPoint(start, control, end, clamped);
    final glowPaint = Paint()
      ..color = sunColor.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(sunPos, 6.2, glowPaint);

    final orbPaint = Paint()
      ..color = sunColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(sunPos, 3.8, orbPaint);
  }

  Offset _quadraticPoint(Offset p0, Offset p1, Offset p2, double t) {
    final inv = 1 - t;
    final x = inv * inv * p0.dx + 2 * inv * t * p1.dx + t * t * p2.dx;
    final y = inv * inv * p0.dy + 2 * inv * t * p1.dy + t * t * p2.dy;
    return Offset(x, y);
  }

  @override
  bool shouldRepaint(covariant _DaylightArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.sunColor != sunColor;
  }
}

class _SunHorizonIcon extends StatelessWidget {
  const _SunHorizonIcon({required this.isSunrise, required this.color});

  final bool isSunrise;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(12, 12),
      painter: _SunHorizonIconPainter(isSunrise: isSunrise, color: color),
    );
  }
}

class _SunHorizonIconPainter extends CustomPainter {
  const _SunHorizonIconPainter({required this.isSunrise, required this.color});

  final bool isSunrise;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round;

    final horizonY = size.height * 0.78;
    canvas.drawLine(
      Offset(1, horizonY),
      Offset(size.width - 1, horizonY),
      paint,
    );

    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, horizonY),
      width: size.width * 0.55,
      height: size.width * 0.55,
    );
    canvas.drawArc(rect, math.pi, math.pi, false, paint);

    final midX = size.width / 2;
    if (isSunrise) {
      canvas.drawLine(Offset(midX, 1.5), Offset(midX, 3.6), paint);
      canvas.drawLine(Offset(2.5, 4.2), Offset(3.8, 5.4), paint);
      canvas.drawLine(
        Offset(size.width - 2.5, 4.2),
        Offset(size.width - 3.8, 5.4),
        paint,
      );
    } else {
      canvas.drawLine(Offset(midX, 2.0), Offset(midX, 5.0), paint);
      canvas.drawLine(Offset(midX - 1.8, 3.6), Offset(midX, 5.0), paint);
      canvas.drawLine(Offset(midX + 1.8, 3.6), Offset(midX, 5.0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SunHorizonIconPainter oldDelegate) {
    return oldDelegate.isSunrise != isSunrise || oldDelegate.color != color;
  }
}
