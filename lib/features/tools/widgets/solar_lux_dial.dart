import 'dart:math' as math;

import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/light_meter_service.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:material_ui/material_ui.dart';

/// Animated botanical solar-lux gauge displaying Lux, Foot-Candles, and the
/// classified Leafia [LightLevel] tier.
class SolarLuxDial extends StatelessWidget {
  const SolarLuxDial({
    super.key,
    required this.lux,
    this.isLocked = false,
    this.holdProgress,
    this.isSteady = true,
  });

  final double lux;
  final bool isLocked;

  /// Non-null (`0.0..1.0`) while the 3-second stability averaging hold is active.
  final double? holdProgress;
  final bool isSteady;

  static Color accentForLevel(LightLevel level, [LeafiaPalette? palette]) {
    final p = palette ?? LeafiaPalette.light();
    return switch (level) {
      LightLevel.low => p.textMuted,
      LightLevel.mediumIndirect => p.forestGreen,
      LightLevel.brightIndirect => p.sunAmber,
      LightLevel.partialDirect => p.terracottaDeep,
    };
  }

  static Color tintForLevel(LightLevel level, [LeafiaPalette? palette]) {
    final p = palette ?? LeafiaPalette.light();
    return switch (level) {
      LightLevel.low => p.surfaceSubtle,
      LightLevel.mediumIndirect => p.sageTint,
      LightLevel.brightIndirect => p.terracottaTint,
      LightLevel.partialDirect => p.terracottaTint,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final targetFraction = LightMeterService.luxToDialFraction(lux);
    final level = LightMeterService.classifyLux(lux);
    final bandInfo = LightMeterService.bandInfoFor(level);
    final accent = accentForLevel(level, palette);
    final tint = tintForLevel(level, palette);

    return Semantics(
      label:
          'Light meter reading ${LightMeterService.formatLux(lux)}, ${LightMeterService.formatFootCandles(lux)}, ${level.displayName}',
      child: SizedBox(
        height: 236,
        width: double.infinity,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: targetFraction),
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          builder: (context, animatedFraction, _) {
            return CustomPaint(
              painter: _SolarLuxDialPainter(
                fraction: animatedFraction,
                activeColor: accent,
                holdProgress: holdProgress,
                palette: palette,
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (holdProgress != null)
                        Container(
                          margin: const EdgeInsets.only(
                            bottom: LeafiaSpacing.gutterXs,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: LeafiaSpacing.gutterSm,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: context.leafia.sageTint,
                            borderRadius: LeafiaRadii.borderFull,
                          ),
                          child: Text(
                            isSteady
                                ? 'Averaging… ${(holdProgress! * 100).round()}%'
                                : 'Hold steady… ${(holdProgress! * 100).round()}%',
                            style: LeafiaTypography.tabular(
                              LeafiaTypography.labelSm,
                            ).copyWith(color: context.leafia.onSageTint),
                          ),
                        )
                      else if (isLocked)
                        Container(
                          margin: const EdgeInsets.only(
                            bottom: LeafiaSpacing.gutterXs,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: LeafiaSpacing.gutterSm,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: context.leafia.sageTint,
                            borderRadius: LeafiaRadii.borderFull,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.lock_outline_rounded,
                                size: 12,
                                color: context.leafia.forestGreen,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '3s Average Locked',
                                style: LeafiaTypography.labelSm.copyWith(
                                  color: context.leafia.onSageTint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      Text(
                        key: const ValueKey('light-meter-lux-readout'),
                        LightMeterService.formatLux(lux),
                        style: LeafiaTypography.tabular(
                          LeafiaTypography.headlineLg,
                        ).copyWith(color: context.leafia.onSurfaceCard),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        key: const ValueKey('light-meter-fc-readout'),
                        LightMeterService.formatFootCandles(lux),
                        style: LeafiaTypography.tabular(
                          LeafiaTypography.bodyMd,
                        ).copyWith(color: context.leafia.textMuted),
                      ),
                      const SizedBox(height: LeafiaSpacing.gutterSm),
                      Container(
                        key: const ValueKey('light-meter-band-pill'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: LeafiaSpacing.gutterMd,
                          vertical: LeafiaSpacing.gutterXs,
                        ),
                        decoration: BoxDecoration(
                          color: tint,
                          borderRadius: LeafiaRadii.borderFull,
                          border: Border.all(
                            color: accent.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          '${level.displayName} • ${bandInfo.rangeLabel}',
                          style: LeafiaTypography.tabular(
                            LeafiaTypography.labelSm,
                          ).copyWith(color: accent),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SolarLuxDialPainter extends CustomPainter {
  const _SolarLuxDialPainter({
    required this.fraction,
    required this.activeColor,
    required this.holdProgress,
    required this.palette,
  });

  final double fraction;
  final Color activeColor;
  final double? holdProgress;
  final LeafiaPalette palette;

  // Sweep 220° from bottom-left (160°) across the top to bottom-right (20°).
  static const double _startAngle = 160 * math.pi / 180;
  static const double _totalSweep = 220 * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.56);
    final radius = math.min(size.width / 2 - 28, size.height * 0.48);
    if (radius <= 20) return;

    final rect = Rect.fromCircle(center: center, radius: radius);

    // 4 subtle botanical band segments along the background track.
    final bandColors = <Color>[
      palette.outlineSubtle,
      palette.sageBorder,
      palette.sunAmber.withValues(alpha: 0.35),
      palette.terracottaClay.withValues(alpha: 0.35),
    ];

    const gapAngle = 0.035;
    final segmentSweep = (_totalSweep - gapAngle * 3) / 4;

    for (var i = 0; i < 4; i++) {
      final segStart = _startAngle + i * (segmentSweep + gapAngle);
      final trackPaint = Paint()
        ..color = bandColors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, segStart, segmentSweep, false, trackPaint);
    }

    // Active illuminated progress sweep.
    final clamped = fraction.clamp(0.0, 1.0);
    if (clamped > 0.005) {
      final activePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        _startAngle,
        _totalSweep * clamped,
        false,
        activePaint,
      );
    }

    // Optional 3-second stability hold inner ring.
    final hold = holdProgress;
    if (hold != null && hold > 0) {
      final innerRect = Rect.fromCircle(center: center, radius: radius - 18);
      final holdTrackPaint = Paint()
        ..color = palette.sageTint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        innerRect,
        _startAngle,
        _totalSweep,
        false,
        holdTrackPaint,
      );

      final holdFillPaint = Paint()
        ..color = palette.forestGreen
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        innerRect,
        _startAngle,
        _totalSweep * hold.clamp(0.0, 1.0),
        false,
        holdFillPaint,
      );
    }

    // Glowing solar indicator dot at the current angle.
    final indicatorAngle = _startAngle + _totalSweep * clamped;
    final dotCenter = Offset(
      center.dx + radius * math.cos(indicatorAngle),
      center.dy + radius * math.sin(indicatorAngle),
    );

    final haloPaint = Paint()
      ..color = activeColor.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(dotCenter, 14, haloPaint);

    final rimPaint = Paint()
      ..color = palette.surfaceCard
      ..style = PaintingStyle.fill;
    canvas.drawCircle(dotCenter, 9, rimPaint);

    final corePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(dotCenter, 6, corePaint);

    // Subtle band threshold ticks at 0, 500, 2.5k, 10k, 30k.
    const labels = <(double, String)>[
      (0.0, '0'),
      (0.25, '500'),
      (0.50, '2.5k'),
      (0.75, '10k'),
      (1.0, '30k+'),
    ];
    for (final (pos, label) in labels) {
      final angle = _startAngle + _totalSweep * pos;
      final labelRadius = radius + 22;
      final posOffset = Offset(
        center.dx + labelRadius * math.cos(angle),
        center.dy + labelRadius * math.sin(angle),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: LeafiaTypography.tabular(
            LeafiaTypography.bodySm,
          ).copyWith(fontSize: 10, color: palette.textMuted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(posOffset.dx - tp.width / 2, posOffset.dy - tp.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SolarLuxDialPainter oldDelegate) {
    return oldDelegate.fraction != fraction ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.holdProgress != holdProgress ||
        oldDelegate.palette != palette;
  }
}
