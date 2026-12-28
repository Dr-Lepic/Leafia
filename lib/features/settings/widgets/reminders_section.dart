import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/notification_service.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/providers/settings_providers.dart';
import 'package:leafia/features/settings/widgets/settings_section_card.dart';
import 'package:material_ui/material_ui.dart';

/// Section 1 of Settings: Morning Digest, optional Evening Check-in,
/// and Play Store–compliant test reminder trigger.
class RemindersSection extends ConsumerStatefulWidget {
  const RemindersSection({super.key});

  @override
  ConsumerState<RemindersSection> createState() => _RemindersSectionState();
}

class _RemindersSectionState extends ConsumerState<RemindersSection> {
  bool _isBusy = false;

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleMorning(
    bool enabled,
    NotificationPreferences prefs,
  ) async {
    if (_isBusy) return;
    HapticFeedback.selectionClick();
    setState(() => _isBusy = true);
    try {
      final succeeded = await ref
          .read(notificationPrefsProvider.notifier)
          .setMorningDigestEnabled(enabled);
      if (!succeeded) {
        _showSnackBar(
          'Notification permission was denied. Enable notifications in Android Settings to use reminders.',
        );
      } else if (enabled) {
        final label = formatClockTime(prefs.morningHour, prefs.morningMinute);
        _showSnackBar('Morning digest scheduled for $label');
      } else {
        _showSnackBar('Morning digest turned off');
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _toggleEvening(
    bool enabled,
    NotificationPreferences prefs,
  ) async {
    if (_isBusy) return;
    HapticFeedback.selectionClick();
    setState(() => _isBusy = true);
    try {
      final succeeded = await ref
          .read(notificationPrefsProvider.notifier)
          .setEveningCheckEnabled(enabled);
      if (!succeeded) {
        _showSnackBar(
          'Notification permission was denied. Enable notifications in Android Settings to use reminders.',
        );
      } else if (enabled) {
        final label = formatClockTime(prefs.eveningHour, prefs.eveningMinute);
        _showSnackBar('Evening check-in scheduled for $label');
      } else {
        _showSnackBar('Evening check-in turned off');
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _pickMorningTime(NotificationPreferences prefs) async {
    if (_isBusy) return;
    HapticFeedback.selectionClick();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: prefs.morningHour,
        minute: prefs.morningMinute,
      ),
      helpText: 'Morning Digest Time',
    );
    if (picked == null || !mounted) return;
    setState(() => _isBusy = true);
    try {
      await ref
          .read(notificationPrefsProvider.notifier)
          .setMorningTime(picked.hour, picked.minute);
      final label = formatClockTime(picked.hour, picked.minute);
      _showSnackBar('Morning digest time updated to $label');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _pickEveningTime(NotificationPreferences prefs) async {
    if (_isBusy) return;
    HapticFeedback.selectionClick();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: prefs.eveningHour,
        minute: prefs.eveningMinute,
      ),
      helpText: 'Evening Check-in Time',
    );
    if (picked == null || !mounted) return;
    setState(() => _isBusy = true);
    try {
      await ref
          .read(notificationPrefsProvider.notifier)
          .setEveningTime(picked.hour, picked.minute);
      final label = formatClockTime(picked.hour, picked.minute);
      _showSnackBar('Evening check-in time updated to $label');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _handleSendTestReminder() async {
    if (_isBusy) return;
    HapticFeedback.selectionClick();
    setState(() => _isBusy = true);
    try {
      final sent = await ref
          .read(notificationPrefsProvider.notifier)
          .sendTestReminder();
      if (sent) {
        _showSnackBar('Test reminder sent');
      } else {
        _showSnackBar(
          'Notification permission is required to send a test reminder.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefsAsync = ref.watch(notificationPrefsProvider);
    final prefs =
        prefsAsync.asData?.value ?? const NotificationPreferences();

    return SettingsSectionCard(
      key: const ValueKey('settings-reminders-section'),
      icon: Icons.notifications_outlined,
      title: 'Daily Care Reminders',
      subtitle: 'Gentle local alerts with zero cloud dependency',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ReminderRow(
            title: 'Morning Digest',
            subtitle: 'Single daily summary of plants due today',
            enabled: prefs.morningDigestEnabled,
            timeLabel: formatClockTime(prefs.morningHour, prefs.morningMinute),
            switchKey: const ValueKey('morning-digest-switch'),
            timeChipKey: const ValueKey('morning-time-chip'),
            busy: _isBusy,
            onToggle: (value) => _toggleMorning(value, prefs),
            onTimeTap: () => _pickMorningTime(prefs),
          ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: LeafiaSpacing.gutterMd),
            child: Divider(height: 1, color: context.leafia.outlineSubtle),
          ),
          _ReminderRow(
            title: 'Evening Check-in',
            subtitle: 'Optional nudge for tasks still waiting',
            enabled: prefs.eveningCheckEnabled,
            timeLabel: formatClockTime(prefs.eveningHour, prefs.eveningMinute),
            switchKey: const ValueKey('evening-check-switch'),
            timeChipKey: const ValueKey('evening-time-chip'),
            busy: _isBusy,
            onToggle: (value) => _toggleEvening(value, prefs),
            onTimeTap: () => _pickEveningTime(prefs),
          ),
          const SizedBox(height: LeafiaSpacing.gutterLg),
          TactileButton.subtle(
            key: const ValueKey('send-test-reminder-button'),
            label: 'Send Test Reminder',
            icon: Icons.notifications_active_outlined,
            expand: true,
            onPressed: _isBusy ? null : _handleSendTestReminder,
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          const Text(
            'Battery-friendly inexact reminders • Survives restarts • Permission requested only when enabled',
            style: LeafiaTypography.bodySm,
          ),
        ],
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.timeLabel,
    required this.switchKey,
    required this.timeChipKey,
    required this.busy,
    required this.onToggle,
    required this.onTimeTap,
  });

  final String title;
  final String subtitle;
  final bool enabled;
  final String timeLabel;
  final Key switchKey;
  final Key timeChipKey;
  final bool busy;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTimeTap;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: LeafiaTypography.labelLg),
                  const SizedBox(height: 2),
                  Text(subtitle, style: LeafiaTypography.bodySm),
                ],
              ),
            ),
            const SizedBox(width: LeafiaSpacing.gutterSm),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Center(
                child: Switch(
                  key: switchKey,
                  value: enabled,
                  activeThumbColor: context.leafia.onForestGreen,
                  activeTrackColor: context.leafia.forestGreen,
                  inactiveThumbColor: context.leafia.textMuted,
                  inactiveTrackColor: context.leafia.surfaceSubtle,
                  onChanged: busy ? null : onToggle,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: LeafiaSpacing.gutterXs),
        Semantics(
          button: true,
          label: 'Change $title time, currently $timeLabel',
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: timeChipKey,
              borderRadius: LeafiaRadii.borderFull,
              onTap: busy ? null : onTimeTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Align(
                  alignment: Alignment.centerLeft,
                  widthFactor: 1.0,
                  child: AnimatedContainer(
                    duration: disableAnimations
                        ? Duration.zero
                        : LeafiaMotion.tapPressDuration,
                    curve: LeafiaMotion.tapPressCurve,
                    padding: const EdgeInsets.symmetric(
                      horizontal: LeafiaSpacing.gutterMd,
                      vertical: LeafiaSpacing.gutterSm,
                    ),
                    decoration: BoxDecoration(
                      color: enabled
                          ? context.leafia.sageTint
                          : context.leafia.surfaceSubtle,
                      borderRadius: LeafiaRadii.borderFull,
                      border: Border.all(
                        color: enabled
                            ? context.leafia.sageBorder
                            : context.leafia.outlineSubtle,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 16,
                          color: enabled
                              ? context.leafia.forestGreen
                              : context.leafia.textMuted,
                        ),
                        const SizedBox(width: LeafiaSpacing.gutterXs),
                        Text(
                          timeLabel,
                          style: LeafiaTypography.tabular(
                            LeafiaTypography.labelSm,
                          ).copyWith(
                            color: enabled
                                ? context.leafia.onSageTint
                                : context.leafia.onSurfaceSubtle,
                          ),
                        ),
                        const SizedBox(width: LeafiaSpacing.gutterXs),
                        Icon(
                          Icons.edit_outlined,
                          size: 14,
                          color: enabled
                              ? context.leafia.forestGreen
                              : context.leafia.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
