import 'dart:math' as math;

import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/daylight_arc_widget.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Returns a warm time-of-day greeting for [hour] (`0..23`).
String greetingForHour(int hour) {
  if (hour >= 5 && hour < 12) return 'Good Morning';
  if (hour >= 12 && hour < 17) return 'Good Afternoon';
  return 'Good Evening';
}

const List<String> _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Formats `Day, Mon D • 22°C • 64%` matching Stitch `today_dashboard`.
String formatTodayMetaLine(DateTime now, TodayWeatherContext weather) {
  final dayName = _weekdays[now.weekday - 1];
  final monthName = _months[now.month - 1];
  return '$dayName, $monthName ${now.day} • ${weather.temperatureC}°C • ${weather.humidityPercent}%';
}

/// Top header for the Today Dashboard: weather/date + floating daylight arc,
/// dynamic greeting, circular progress pill, and quick-add `+` button.
class TodayHeader extends StatelessWidget {
  const TodayHeader({
    super.key,
    required this.now,
    required this.weather,
    required this.completedCount,
    required this.totalCount,
    required this.onQuickAddPressed,
  });

  final DateTime now;
  final TodayWeatherContext weather;
  final int completedCount;
  final int totalCount;
  final VoidCallback onQuickAddPressed;

  @override
  Widget build(BuildContext context) {
    final progress = totalCount <= 0
        ? 0.0
        : (completedCount / totalCount).clamp(0.0, 1.0);
    final textScale = (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(
      1.0,
      3.0,
    );

    final quickAddButton = Semantics(
      button: true,
      label: 'Quick add',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onQuickAddPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: LeafiaColors.surfaceCard,
                  shape: BoxShape.circle,
                  border: Border.all(color: LeafiaColors.outlineSubtle),
                  boxShadow: LeafiaShadows.pill,
                ),
                child: const Icon(
                  Icons.add,
                  color: LeafiaColors.forestGreen,
                  size: 22,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final progressPill = _ProgressPill(
      progress: progress,
      completedCount: completedCount,
      totalCount: totalCount,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompactHeader =
            constraints.maxWidth < 380 || textScale > 1.15;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Date + weather summary on left, floating DaylightArcWidget on right
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: LeafiaSpacing.gutterSm,
                runSpacing: LeafiaSpacing.gutterXs,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.wb_sunny_rounded,
                        size: 15,
                        color: LeafiaColors.sunAmber,
                      ),
                      const SizedBox(width: LeafiaSpacing.gutterXs),
                      Flexible(
                        child: Text(
                          formatTodayMetaLine(now, weather),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LeafiaTypography.tabular(
                            LeafiaTypography.labelSm,
                          ),
                        ),
                      ),
                    ],
                  ),
                  DaylightArcWidget(
                    now: now,
                    sunrise: weather.sunrise,
                    sunset: weather.sunset,
                  ),
                ],
              ),
            ),
            const SizedBox(height: LeafiaSpacing.gutterSm),
            // Row 2: Greeting + Circular Progress Pill + Quick-Add "+"
            if (isCompactHeader) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      greetingForHour(now.hour),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: LeafiaTypography.headlineLgMobile,
                    ),
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterXs),
                  quickAddButton,
                ],
              ),
              const SizedBox(height: LeafiaSpacing.gutterXs),
              progressPill,
            ] else
              Row(
                children: [
                  Expanded(
                    child: Text(
                      greetingForHour(now.hour),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LeafiaTypography.headlineLgMobile,
                    ),
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  progressPill,
                  const SizedBox(width: LeafiaSpacing.gutterXs),
                  quickAddButton,
                ],
              ),
          ],
        );
      },
    );
  }
}

class _ProgressPill extends StatelessWidget {
  const _ProgressPill({
    required this.progress,
    required this.completedCount,
    required this.totalCount,
  });

  final double progress;
  final int completedCount;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterMd,
        vertical: LeafiaSpacing.gutterSm,
      ),
      decoration: BoxDecoration(
        color: LeafiaColors.surfaceCard,
        borderRadius: LeafiaRadii.borderFull,
        border: Border.all(color: LeafiaColors.outlineSubtle),
        boxShadow: LeafiaShadows.pill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: progress),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : LeafiaMotion.waterFillDuration,
            curve: LeafiaMotion.waterFillCurve,
            builder: (context, animatedValue, _) {
              return CustomPaint(
                size: const Size(24, 24),
                painter: _RingPainter(progress: animatedValue),
              );
            },
          ),
          const SizedBox(width: LeafiaSpacing.gutterSm),
          Text(
            '$completedCount of $totalCount tasks done',
            style: LeafiaTypography.tabular(
              LeafiaTypography.labelSm,
            ).copyWith(color: LeafiaColors.onSurfaceCard),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 3.2;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = LeafiaColors.waterTint
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0) {
      final arcPaint = Paint()
        ..color = LeafiaColors.waterBlue
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        math.pi * 2 * clamped,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
