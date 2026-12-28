import 'package:leafia/app/theme.dart';
import 'package:material_ui/material_ui.dart';

const List<String> _shortMonths = [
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

/// Formats a 24-hour [hour]:[minute] pair into a 12-hour clock label with
/// zero-padded hour/minute (`08:00 AM`, `07:00 PM`) for crisp tabular display.
String formatClockTime(int hour, int minute) {
  final safeHour = hour.clamp(0, 23);
  final safeMinute = minute.clamp(0, 59);
  final isPm = safeHour >= 12;
  final displayHour = safeHour % 12 == 0 ? 12 : safeHour % 12;
  final hh = displayHour.toString().padLeft(2, '0');
  final mm = safeMinute.toString().padLeft(2, '0');
  final period = isPm ? 'PM' : 'AM';
  return '$hh:$mm $period';
}

/// Formats a compact human-readable local date & time (`Dec 10, 2026 • 09:30 AM`).
String formatDateTimeShort(DateTime dateTime) {
  final local = dateTime.toLocal();
  final month = _shortMonths[local.month - 1];
  final time = formatClockTime(local.hour, local.minute);
  return '$month ${local.day}, ${local.year} • $time';
}

/// Formats a byte count into `B`, `KB`, or `MB` for backup size display.
String formatByteSize(int bytes) {
  if (bytes < 0) return '0 B';
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024.0;
  if (kb < 1024.0) {
    return '${kb.toStringAsFixed(kb >= 100 ? 0 : 1)} KB';
  }
  final mb = kb / 1024.0;
  return '${mb.toStringAsFixed(mb >= 100 ? 0 : 1)} MB';
}

/// Shared Leafwise Botanical elevated section card for Settings.
class SettingsSectionCard extends StatelessWidget {
  const SettingsSectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    this.iconBackground,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Color? iconBackground;
  final Color? iconColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final resolvedIconBg = iconBackground ?? palette.sageTint;
    final resolvedIconFg = iconColor ?? palette.forestGreen;
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: palette.outlineSubtle),
        boxShadow: palette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: resolvedIconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: resolvedIconFg),
              ),
              const SizedBox(width: LeafiaSpacing.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: LeafiaTypography.titleMd.copyWith(
                        color: palette.onSurfaceCard,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: LeafiaTypography.bodySm.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: LeafiaSpacing.gutterSm),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterLg),
          child,
        ],
      ),
    );
  }
}
