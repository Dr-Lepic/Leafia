import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/app_update_service.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/providers/update_providers.dart';
import 'package:material_ui/material_ui.dart';

final Expando<bool> _openSheetByNavigator = Expando<bool>(
  'leafia_update_sheet_open',
);

/// Presents the Leafwise Botanical in-app update sheet as a bottom sheet on
/// phones and a centered floating modal sheet (`<= 520dp`) on tablets.
Future<void> showUpdateAvailableSheet(
  BuildContext context, {
  AppUpdateRelease? release,
}) async {
  final navigator = Navigator.maybeOf(context);
  if (navigator != null && _openSheetByNavigator[navigator] == true) return;
  if (navigator != null) {
    _openSheetByNavigator[navigator] = true;
  }
  try {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (sheetContext) => UpdateAvailableSheet(initialRelease: release),
    );
  } finally {
    if (navigator != null) {
      _openSheetByNavigator[navigator] = false;
    }
  }
}

/// Tactile Leafwise Botanical update prompt with `Update Now`, `Ignore`,
/// expandable inline `Details` release notes, live download progress, and
/// Android install-permission guidance.
class UpdateAvailableSheet extends ConsumerStatefulWidget {
  const UpdateAvailableSheet({super.key, this.initialRelease});

  final AppUpdateRelease? initialRelease;

  @override
  ConsumerState<UpdateAvailableSheet> createState() =>
      _UpdateAvailableSheetState();
}

class _UpdateAvailableSheetState extends ConsumerState<UpdateAvailableSheet>
    with WidgetsBindingObserver {
  bool _showDetails = false;
  bool _resumingInstallCheck = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    final updateState = ref.read(appUpdateProvider);
    if (updateState.phase != AppUpdatePhase.needsInstallPermission ||
        _resumingInstallCheck) {
      return;
    }
    _resumingInstallCheck = true;
    unawaited(_autoResumeIfPermitted());
  }

  Future<void> _autoResumeIfPermitted() async {
    try {
      final permitted = await ref
          .read(appUpdateServiceProvider)
          .canRequestPackageInstalls();
      if (!mounted || !permitted) return;
      await ref.read(appUpdateProvider.notifier).resumeInstallIfPermitted();
    } finally {
      _resumingInstallCheck = false;
    }
  }

  Future<void> _handleIgnore() async {
    HapticFeedback.selectionClick();
    await ref.read(appUpdateProvider.notifier).ignoreAvailableRelease();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _toggleDetails() {
    HapticFeedback.selectionClick();
    setState(() => _showDetails = !_showDetails);
  }

  Future<void> _handleUpdateNow() async {
    HapticFeedback.mediumImpact();
    await ref.read(appUpdateProvider.notifier).startDownloadAndInstall();
  }

  void _handleCancelDownload() {
    HapticFeedback.selectionClick();
    ref.read(appUpdateProvider.notifier).cancelDownload();
  }

  Future<void> _handleOpenPermissionSettings() async {
    HapticFeedback.selectionClick();
    await ref.read(appUpdateProvider.notifier).openInstallPermissionSettings();
  }

  Future<void> _handleResumeInstall() async {
    HapticFeedback.mediumImpact();
    await ref.read(appUpdateProvider.notifier).resumeInstallIfPermitted();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final updateState = ref.watch(appUpdateProvider);
    final service = ref.watch(appUpdateServiceProvider);
    final release = updateState.availableRelease ?? widget.initialRelease;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 600;

    if (release == null) {
      return const SizedBox.shrink();
    }

    final isDownloading = updateState.phase == AppUpdatePhase.downloading;
    final isNeedsPermission =
        updateState.phase == AppUpdatePhase.needsInstallPermission;
    final isInstalling = updateState.phase == AppUpdatePhase.installing;
    final hasError =
        updateState.phase == AppUpdatePhase.error &&
        (updateState.errorMessage?.isNotEmpty ?? false);

    final sheetRadius = isWide
        ? LeafiaRadii.borderXl
        : const BorderRadius.vertical(top: Radius.circular(LeafiaRadii.xl));

    return PopScope(
      canPop: !isDownloading,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          isWide ? LeafiaSpacing.gutterLg : 0,
          LeafiaSpacing.gutterLg,
          isWide ? LeafiaSpacing.gutterLg : 0,
          isWide ? LeafiaSpacing.gutterLg : 0,
        ),
        child: Container(
          key: const ValueKey('update-available-sheet'),
          decoration: BoxDecoration(
            color: palette.surfaceCard,
            borderRadius: sheetRadius,
            border: Border.all(
              color: palette.isDark
                  ? palette.sageBorder
                  : palette.outlineSubtle,
            ),
            boxShadow: palette.cardShadow,
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                LeafiaSpacing.section,
                LeafiaSpacing.gutterMd,
                LeafiaSpacing.section,
                LeafiaSpacing.section,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isWide) ...[
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: palette.outlineSubtle,
                          borderRadius: LeafiaRadii.borderFull,
                        ),
                      ),
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterLg),
                  ] else
                    const SizedBox(height: LeafiaSpacing.gutterXs),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SheetHeader(
                            currentVersionName: service.currentVersionName,
                            release: release,
                          ),
                          const SizedBox(height: LeafiaSpacing.gutterMd),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Icon(
                                  Icons.verified_user_outlined,
                                  size: 16,
                                  color: palette.forestGreen,
                                ),
                              ),
                              const SizedBox(width: LeafiaSpacing.gutterSm),
                              Expanded(
                                child: Text(
                                  'Your plants, care history, and photos stay safely on this device.',
                                  style: LeafiaTypography.bodyMd.copyWith(
                                    color: palette.onSurfaceSubtle,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          AnimatedSize(
                            duration: disableAnimations
                                ? Duration.zero
                                : LeafiaMotion.accordionToggleDuration,
                            curve: LeafiaMotion.accordionToggleCurve,
                            alignment: Alignment.topCenter,
                            child: _showDetails
                                ? Padding(
                                    padding: const EdgeInsets.only(
                                      top: LeafiaSpacing.gutterLg,
                                    ),
                                    child: _ReleaseNotesPanel(release: release),
                                  )
                                : const SizedBox.shrink(),
                          ),
                          if (hasError) ...[
                            const SizedBox(height: LeafiaSpacing.gutterLg),
                            _InlineNoticeBanner(
                              key: const ValueKey('update-error-banner'),
                              backgroundColor: palette.terracottaTint,
                              foregroundColor: palette.onTerracottaTint,
                              icon: Icons.error_outline_rounded,
                              message: updateState.errorMessage!,
                            ),
                          ],
                          if (isNeedsPermission) ...[
                            const SizedBox(height: LeafiaSpacing.gutterLg),
                            _InlineNoticeBanner(
                              key: const ValueKey('update-permission-banner'),
                              backgroundColor: palette.sageTint,
                              foregroundColor: palette.onSageTint,
                              icon: Icons.admin_panel_settings_outlined,
                              message:
                                  'Allow Leafia under "Install unknown apps" in Android Settings, then return here to finish updating.',
                            ),
                          ],
                          if (isInstalling) ...[
                            const SizedBox(height: LeafiaSpacing.gutterLg),
                            _InlineNoticeBanner(
                              key: const ValueKey('update-installing-banner'),
                              backgroundColor: palette.sageTint,
                              foregroundColor: palette.onSageTint,
                              icon: Icons.check_circle_outline_rounded,
                              message:
                                  'Android installer opened. Confirm Update in the system prompt to finish.',
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: LeafiaSpacing.gutterXl),
                  if (isDownloading)
                    _DownloadingFooter(
                      progress: updateState.downloadProgress,
                      fallbackTotalBytes: release.apkSizeBytes,
                      onCancel: _handleCancelDownload,
                    )
                  else if (isNeedsPermission)
                    _PermissionFooter(
                      onOpenSettings: _handleOpenPermissionSettings,
                      onResumeInstall: _handleResumeInstall,
                      onClose: () => Navigator.of(context).pop(),
                    )
                  else
                    _DefaultActionsFooter(
                      showDetails: _showDetails,
                      primaryLabel: hasError
                          ? 'Try Again'
                          : (isInstalling
                                ? 'Open Installer Again'
                                : 'Update Now'),
                      primaryIcon: hasError
                          ? Icons.refresh_rounded
                          : (isInstalling
                                ? Icons.install_mobile_rounded
                                : Icons.download_rounded),
                      onUpdateNow: isInstalling
                          ? _handleResumeInstall
                          : _handleUpdateNow,
                      onIgnore: _handleIgnore,
                      onToggleDetails: _toggleDetails,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.currentVersionName,
    required this.release,
  });

  final String currentVersionName;
  final AppUpdateRelease release;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: palette.sageTint,
            shape: BoxShape.circle,
            border: Border.all(
              color: palette.isDark
                  ? palette.sageBorder
                  : palette.forestGreen.withValues(alpha: 0.16),
            ),
          ),
          child: Icon(
            Icons.system_update_rounded,
            size: 24,
            color: palette.forestGreen,
          ),
        ),
        const SizedBox(width: LeafiaSpacing.gutterMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Leafia update ready',
                style: LeafiaTypography.headlineMd.copyWith(
                  color: palette.onSurfaceCard,
                ),
              ),
              const SizedBox(height: LeafiaSpacing.gutterSm),
              Wrap(
                spacing: LeafiaSpacing.gutterSm,
                runSpacing: LeafiaSpacing.gutterXs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    key: const ValueKey('update-version-pill'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: LeafiaSpacing.gutterSm + 2,
                      vertical: LeafiaSpacing.gutterXs,
                    ),
                    decoration: BoxDecoration(
                      color: palette.sageTint,
                      borderRadius: LeafiaRadii.borderFull,
                    ),
                    child: Text(
                      'v$currentVersionName → v${release.versionName}',
                      style: LeafiaTypography.tabular(
                        LeafiaTypography.labelSm.copyWith(
                          color: palette.onSageTint,
                        ),
                      ),
                    ),
                  ),
                  if (release.isPrerelease)
                    Container(
                      key: const ValueKey('update-beta-chip'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: LeafiaSpacing.gutterSm,
                        vertical: LeafiaSpacing.gutterXs,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surfaceSubtle,
                        borderRadius: LeafiaRadii.borderFull,
                        border: Border.all(color: palette.outlineSubtle),
                      ),
                      child: Text(
                        'Beta',
                        style: LeafiaTypography.labelSm.copyWith(
                          color: palette.onSurfaceSubtle,
                        ),
                      ),
                    ),
                  if (release.apkSizeBytes > 0)
                    Text(
                      release.formattedSize,
                      key: const ValueKey('update-apk-size'),
                      style: LeafiaTypography.tabular(
                        LeafiaTypography.bodySm.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReleaseNotesPanel extends StatelessWidget {
  const _ReleaseNotesPanel({required this.release});

  final AppUpdateRelease release;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final blocks = release.noteBlocks;
    final publishedLabel = _formatPublishedDate(release.publishedAt);

    return Container(
      key: const ValueKey('update-release-notes-panel'),
      width: double.infinity,
      constraints: const BoxConstraints(maxHeight: 220),
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: LeafiaRadii.borderMd,
        border: Border.all(color: palette.outlineSubtle),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    release.title,
                    style: LeafiaTypography.labelLg.copyWith(
                      color: palette.onSurfaceCard,
                    ),
                  ),
                ),
                if (publishedLabel != null) ...[
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  Text(
                    publishedLabel,
                    style: LeafiaTypography.tabular(
                      LeafiaTypography.bodySm.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: LeafiaSpacing.gutterMd),
            for (var i = 0; i < blocks.length; i++)
              _ReleaseNoteLine(block: blocks[i], isFirst: i == 0),
          ],
        ),
      ),
    );
  }

  static String? _formatPublishedDate(DateTime? dt) {
    if (dt == null) return null;
    const months = <String>[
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
    final local = dt.toLocal();
    return '${months[local.month - 1]} ${local.day}, ${local.year}';
  }
}

class _ReleaseNoteLine extends StatelessWidget {
  const _ReleaseNoteLine({required this.block, required this.isFirst});

  final ReleaseNoteBlock block;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;

    switch (block.kind) {
      case ReleaseNoteBlockKind.heading:
        return Padding(
          padding: EdgeInsets.only(
            top: isFirst ? 0 : LeafiaSpacing.gutterMd,
            bottom: LeafiaSpacing.gutterXs,
          ),
          child: Text(
            block.text,
            style: LeafiaTypography.labelLg.copyWith(
              color: palette.onSurfaceCard,
            ),
          ),
        );
      case ReleaseNoteBlockKind.bullet:
        return Padding(
          padding: const EdgeInsets.only(bottom: LeafiaSpacing.gutterXs + 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: palette.forestGreen,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: Text(
                  block.text,
                  style: LeafiaTypography.bodySm.copyWith(
                    color: palette.onSurfaceSubtle,
                  ),
                ),
              ),
            ],
          ),
        );
      case ReleaseNoteBlockKind.paragraph:
        return Padding(
          padding: const EdgeInsets.only(bottom: LeafiaSpacing.gutterSm),
          child: Text(
            block.text,
            style: LeafiaTypography.bodySm.copyWith(
              color: palette.onSurfaceSubtle,
            ),
          ),
        );
    }
  }
}

class _InlineNoticeBanner extends StatelessWidget {
  const _InlineNoticeBanner({
    super.key,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.message,
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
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
              message,
              style: LeafiaTypography.bodySm.copyWith(color: foregroundColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _DefaultActionsFooter extends StatelessWidget {
  const _DefaultActionsFooter({
    required this.showDetails,
    required this.primaryLabel,
    required this.primaryIcon,
    required this.onUpdateNow,
    required this.onIgnore,
    required this.onToggleDetails,
  });

  final bool showDetails;
  final String primaryLabel;
  final IconData primaryIcon;
  final VoidCallback onUpdateNow;
  final VoidCallback onIgnore;
  final VoidCallback onToggleDetails;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TactileButton(
          key: const ValueKey('update-now-button'),
          label: primaryLabel,
          icon: primaryIcon,
          backgroundColor: palette.forestGreen,
          foregroundColor: palette.onForestGreen,
          lipColor: palette.forestGreenLip,
          expand: true,
          onPressed: onUpdateNow,
        ),
        const SizedBox(height: LeafiaSpacing.gutterSm),
        Row(
          children: [
            Expanded(
              child: TactileButton.subtle(
                key: const ValueKey('update-ignore-button'),
                label: 'Ignore',
                icon: Icons.close_rounded,
                expand: true,
                onPressed: onIgnore,
              ),
            ),
            const SizedBox(width: LeafiaSpacing.gutterSm),
            Expanded(
              child: TactileButton.subtle(
                key: const ValueKey('update-details-button'),
                label: showDetails ? 'Hide details' : 'Details',
                icon: showDetails
                    ? Icons.expand_less_rounded
                    : Icons.notes_rounded,
                expand: true,
                onPressed: onToggleDetails,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DownloadingFooter extends StatelessWidget {
  const _DownloadingFooter({
    required this.progress,
    required this.fallbackTotalBytes,
    required this.onCancel,
  });

  final AppUpdateDownloadProgress? progress;
  final int fallbackTotalBytes;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final received = progress?.receivedBytes ?? 0;
    final total = (progress != null && progress!.totalBytes > 0)
        ? progress!.totalBytes
        : fallbackTotalBytes;
    final fraction = progress?.fraction;
    final percent = progress?.percent;

    final progressReadout = total > 0
        ? '${formatUpdateBytes(received)} / ${formatUpdateBytes(total)}'
            '${percent != null ? ' · $percent%' : ''}'
        : formatUpdateBytes(received);

    return Column(
      key: const ValueKey('update-downloading-footer'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Downloading APK…',
                style: LeafiaTypography.labelLg.copyWith(
                  color: palette.onSurfaceCard,
                ),
              ),
            ),
            Text(
              progressReadout,
              key: const ValueKey('update-progress-readout'),
              style: LeafiaTypography.tabular(
                LeafiaTypography.bodySm.copyWith(color: palette.textMuted),
              ),
            ),
          ],
        ),
        const SizedBox(height: LeafiaSpacing.gutterSm),
        ClipRRect(
          borderRadius: LeafiaRadii.borderFull,
          child: SizedBox(
            height: 10,
            child: LinearProgressIndicator(
              value: fraction,
              backgroundColor: palette.surfaceSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(palette.forestGreen),
            ),
          ),
        ),
        const SizedBox(height: LeafiaSpacing.gutterMd),
        TactileButton.subtle(
          key: const ValueKey('update-cancel-download-button'),
          label: 'Cancel Download',
          icon: Icons.close_rounded,
          expand: true,
          onPressed: onCancel,
        ),
      ],
    );
  }
}

class _PermissionFooter extends StatelessWidget {
  const _PermissionFooter({
    required this.onOpenSettings,
    required this.onResumeInstall,
    required this.onClose,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback onResumeInstall;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;

    return Column(
      key: const ValueKey('update-permission-footer'),
      mainAxisSize: MainAxisSize.min,
      children: [
        TactileButton(
          key: const ValueKey('update-open-settings-button'),
          label: 'Open Install Settings',
          icon: Icons.settings_outlined,
          backgroundColor: palette.forestGreen,
          foregroundColor: palette.onForestGreen,
          lipColor: palette.forestGreenLip,
          expand: true,
          onPressed: onOpenSettings,
        ),
        const SizedBox(height: LeafiaSpacing.gutterSm),
        Row(
          children: [
            Expanded(
              child: TactileButton.subtle(
                key: const ValueKey('update-resume-install-button'),
                label: 'Install Now',
                icon: Icons.install_mobile_rounded,
                expand: true,
                onPressed: onResumeInstall,
              ),
            ),
            const SizedBox(width: LeafiaSpacing.gutterSm),
            Expanded(
              child: TactileButton.subtle(
                key: const ValueKey('update-permission-close-button'),
                label: 'Close',
                expand: true,
                onPressed: onClose,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
