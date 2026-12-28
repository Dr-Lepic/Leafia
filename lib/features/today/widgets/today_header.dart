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
/// dynamic greeting, circular progress pill, optional settings shortcut, and
/// quick-add `+` button.
class TodayHeader extends StatelessWidget {
  const TodayHeader({
    super.key,
    required this.now,
    required this.weather,
    required this.completedCount,
    required this.totalCount,
    required this.onQuickAddPressed,
    this.onSettingsPressed,
    this.seasonalBadgeLabel,
  });

  final DateTime now;
  final TodayWeatherContext weather;
  final int completedCount;
  final int totalCount;
  final VoidCallback onQuickAddPressed;
  final VoidCallback? onSettingsPressed;
  final String? seasonalBadgeLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final progress = totalCount <= 0
        ? 0.0
        : (completedCount / totalCount).clamp(0.0, 1.0);
    final textScale = (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(
      1.0,
      3.0,
    );

    Widget buildCircleAction({
      Key? key,
      required String label,
      required IconData icon,
      required VoidCallback onTap,
    }) {
      return Semantics(
        button: true,
        label: label,
        child: Tooltip(
          message: label,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: key,
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: palette.surfaceCard,
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.outlineSubtle),
                      boxShadow: palette.pillShadow,
                    ),
                    child: Icon(
                      icon,
                      color: palette.forestGreen,
                      size: 21,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final quickAddButton = buildCircleAction(
      label: 'Quick add',
      icon: Icons.add,
      onTap: onQuickAddPressed,
    );

    final settingsButton = onSettingsPressed == null
        ? null
        : buildCircleAction(
            key: const ValueKey('today-settings-button'),
            label: 'Settings',
            icon: Icons.settings_outlined,
            onTap: onSettingsPressed!,
          );

    final progressPill = _ProgressPill(
      progress: progress,
      completedCount: completedCount,
      totalCount: totalCount,
    );

    final seasonalPill = seasonalBadgeLabel == null
        ? null
        : Container(
            key: const ValueKey('today-seasonal-badge'),
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.gutterSm,
              vertical: LeafiaSpacing.gutterXs,
            ),
            decoration: BoxDecoration(
              color: palette.sageTint,
              borderRadius: LeafiaRadii.borderFull,
              border: Border.all(color: palette.sageBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.eco_outlined,
                  size: 13,
                  color: palette.onSageTint,
                ),
                const SizedBox(width: LeafiaSpacing.gutterXs),
                Text(
                  seasonalBadgeLabel!,
                  style: LeafiaTypography.tabular(
                    LeafiaTypography.labelSm,
                  ).copyWith(color: palette.onSageTint),
                ),
              ],
            ),
          );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompactHeader =
            constraints.maxWidth < 400 || textScale > 1.15;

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
                      Icon(
                        Icons.wb_sunny_rounded,
                        size: 15,
                        color: palette.sunAmber,
                      ),
                      const SizedBox(width: LeafiaSpacing.gutterXs),
                      Flexible(
                        child: Text(
                          formatTodayMetaLine(now, weather),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LeafiaTypography.tabular(
                            LeafiaTypography.labelSm,
                          ).copyWith(color: palette.textMuted),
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
            // Row 2: Greeting + Circular Progress Pill + Settings + Quick-Add "+"
            if (isCompactHeader) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      greetingForHour(now.hour),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: LeafiaTypography.headlineLgMobile.copyWith(
                        color: palette.onCanvas,
                      ),
                    ),
                  ),
                  if (settingsButton != null) ...[
                    const SizedBox(width: LeafiaSpacing.gutterXs),
                    settingsButton,
                  ],
                  const SizedBox(width: LeafiaSpacing.gutterXs),
                  quickAddButton,
                ],
              ),
              const SizedBox(height: LeafiaSpacing.gutterXs),
              Wrap(
                spacing: LeafiaSpacing.gutterSm,
                runSpacing: LeafiaSpacing.gutterXs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  progressPill,
                  ?seasonalPill,
                ],
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      greetingForHour(now.hour),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LeafiaTypography.headlineLgMobile.copyWith(
                        color: palette.onCanvas,
                      ),
                    ),
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  progressPill,
                  if (settingsButton != null) ...[
                    const SizedBox(width: LeafiaSpacing.gutterXs),
                    settingsButton,
                  ],
                  const SizedBox(width: LeafiaSpacing.gutterXs),
                  quickAddButton,
                ],
              ),
              if (seasonalPill != null) ...[
                const SizedBox(height: LeafiaSpacing.gutterXs),
                seasonalPill,
              ],
            ],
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
    final palette = context.leafia;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterMd,
        vertical: LeafiaSpacing.gutterSm,
      ),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: LeafiaRadii.borderFull,
        border: Border.all(color: palette.outlineSubtle),
        boxShadow: palette.pillShadow,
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
                painter: _RingPainter(
                  progress: animatedValue,
                  trackColor: palette.waterTint,
                  arcColor: palette.waterBlue,
                ),
              );
            },
          ),
          const SizedBox(width: LeafiaSpacing.gutterSm),
          Text(
            '$completedCount of $totalCount tasks done',
            style: LeafiaTypography.tabular(
              LeafiaTypography.labelSm,
            ).copyWith(color: palette.onSurfaceCard),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.arcColor,
  });

  final double progress;
  final Color trackColor;
  final Color arcColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 3.2;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0) {
      final arcPaint = Paint()
        ..color = arcColor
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
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.arcColor != arcColor;
  }
}
