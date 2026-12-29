import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/providers/update_providers.dart';
import 'package:leafia/features/updates/widgets/update_available_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Settings card for checking GitHub Releases for in-app Android updates and
/// opting into beta prerelease notifications.
class AppUpdatesSection extends ConsumerStatefulWidget {
  const AppUpdatesSection({super.key});

  @override
  ConsumerState<AppUpdatesSection> createState() => _AppUpdatesSectionState();
}

class _AppUpdatesSectionState extends ConsumerState<AppUpdatesSection> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (!mounted) return;
      unawaited(ref.read(appUpdateProvider.notifier).loadPreferences());
    });
  }

  Future<void> _handleCheckForUpdates() async {
    HapticFeedback.selectionClick();
    final result = await ref.read(appUpdateProvider.notifier).checkManually();
    if (!mounted) return;
    if (result.hasUpdate && result.release != null) {
      await showUpdateAvailableSheet(context, release: result.release);
    }
  }

  Future<void> _handleTogglePrereleases(bool value) async {
    HapticFeedback.selectionClick();
    await ref.read(appUpdateProvider.notifier).setIncludePrereleases(value);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final updateState = ref.watch(appUpdateProvider);
    final service = ref.watch(appUpdateServiceProvider);
    final isChecking = updateState.phase == AppUpdatePhase.checking;
    final availableRelease = updateState.availableRelease;

    return Container(
      key: const ValueKey('settings-app-updates-section'),
      padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(
          color: palette.isDark ? palette.sageBorder : palette.outlineSubtle,
        ),
        boxShadow: palette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: palette.sageTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.system_update_rounded,
                  size: 20,
                  color: palette.forestGreen,
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'App Updates',
                      style: LeafiaTypography.titleMd.copyWith(
                        color: palette.onSurfaceCard,
                      ),
                    ),
                    Text(
                      'Installed v${service.currentVersionName} · GitHub Releases',
                      style: LeafiaTypography.tabular(
                        LeafiaTypography.bodySm.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterLg),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.gutterMd,
              vertical: LeafiaSpacing.gutterSm,
            ),
            decoration: BoxDecoration(
              color: palette.surfaceSubtle,
              borderRadius: LeafiaRadii.borderMd,
              border: Border.all(color: palette.outlineSubtle),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Include beta releases',
                        style: LeafiaTypography.labelLg.copyWith(
                          color: palette.onSurfaceCard,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Get pre-release builds alongside stable versions.',
                        style: LeafiaTypography.bodySm.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: LeafiaSpacing.gutterSm),
                Semantics(
                  toggled: updateState.includePrereleases,
                  label: 'Include beta releases',
                  child: Switch(
                    key: const ValueKey('settings-include-betas-switch'),
                    value: updateState.includePrereleases,
                    onChanged: _handleTogglePrereleases,
                  ),
                ),
              ],
            ),
          ),
          if (updateState.phase == AppUpdatePhase.upToDate) ...[
            const SizedBox(height: LeafiaSpacing.gutterMd),
            _StatusNotice(
              key: const ValueKey('settings-update-uptodate-notice'),
              backgroundColor: palette.sageTint,
              foregroundColor: palette.onSageTint,
              icon: Icons.check_circle_outline_rounded,
              text: 'Leafia is up to date.',
            ),
          ] else if (updateState.phase == AppUpdatePhase.error &&
              (updateState.errorMessage?.isNotEmpty ?? false)) ...[
            const SizedBox(height: LeafiaSpacing.gutterMd),
            _StatusNotice(
              key: const ValueKey('settings-update-error-notice'),
              backgroundColor: palette.terracottaTint,
              foregroundColor: palette.onTerracottaTint,
              icon: Icons.error_outline_rounded,
              text: updateState.errorMessage!,
            ),
          ] else if (availableRelease != null &&
              updateState.phase == AppUpdatePhase.available) ...[
            const SizedBox(height: LeafiaSpacing.gutterMd),
            _StatusNotice(
              key: const ValueKey('settings-update-available-notice'),
              backgroundColor: palette.sageTint,
              foregroundColor: palette.onSageTint,
              icon: Icons.new_releases_outlined,
              text:
                  'v${availableRelease.versionName} is ready to download and install.',
            ),
          ],
          const SizedBox(height: LeafiaSpacing.gutterMd),
          Row(
            children: [
              Expanded(
                child: TactileButton(
                  key: const ValueKey('settings-check-updates-button'),
                  label: isChecking ? 'Checking…' : 'Check for Updates',
                  icon: isChecking
                      ? Icons.sync_rounded
                      : Icons.system_update_alt_rounded,
                  backgroundColor: palette.forestGreen,
                  foregroundColor: palette.onForestGreen,
                  lipColor: palette.forestGreenLip,
                  expand: true,
                  onPressed: isChecking ? null : _handleCheckForUpdates,
                ),
              ),
              if (availableRelease != null) ...[
                const SizedBox(width: LeafiaSpacing.gutterSm),
                TactileButton.subtle(
                  key: const ValueKey('settings-view-update-button'),
                  label: 'View',
                  icon: Icons.open_in_new_rounded,
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    showUpdateAvailableSheet(
                      context,
                      release: availableRelease,
                    );
                  },
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusNotice extends StatelessWidget {
  const _StatusNotice({
    super.key,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.text,
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterMd,
        vertical: LeafiaSpacing.gutterSm + 2,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: LeafiaRadii.borderMd,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: foregroundColor),
          const SizedBox(width: LeafiaSpacing.gutterSm),
          Expanded(
            child: Text(
              text,
              style: LeafiaTypography.tabular(
                LeafiaTypography.bodySm.copyWith(color: foregroundColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
