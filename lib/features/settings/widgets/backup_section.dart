import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/backup_service.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/providers/settings_providers.dart';
import 'package:leafia/features/settings/widgets/settings_section_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

/// Handler that shares a local `.zip` backup file via the OS share sheet.
typedef BackupShareHandler = Future<void> Function(File zipFile);

/// Provider for 1-tap sharing of local Leafia `.zip` backups via `share_plus`.
///
/// Overridable in widget tests for deterministic verification without platform
/// channels.
final backupShareHandlerProvider = Provider<BackupShareHandler>((ref) {
  return (File zipFile) async {
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(zipFile.path)],
        text: 'Leafia plant backup',
      ),
    );
  };
});

/// Section 3 of Settings: Local ZIP Backup export, file_selector import,
/// recent local backups list, inspected restore confirmation, and safe delete.
class BackupSection extends ConsumerStatefulWidget {
  const BackupSection({super.key});

  @override
  ConsumerState<BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends ConsumerState<BackupSection> {
  bool _isExporting = false;
  bool _isRestoring = false;

  bool get _isBusy => _isExporting || _isRestoring;

  void _showSnackBar(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  String _pluralize(int count, String singular, String plural) {
    return count == 1 ? '$count $singular' : '$count $plural';
  }

  Future<void> _handleShareBackup(File zipFile) async {
    if (_isBusy) return;
    HapticFeedback.selectionClick();
    try {
      final shareHandler = ref.read(backupShareHandlerProvider);
      await shareHandler(zipFile);
    } catch (_) {
      _showSnackBar('Could not share backup archive.');
    }
  }

  Future<void> _handleExportBackup() async {
    if (_isBusy) return;
    HapticFeedback.selectionClick();
    setState(() => _isExporting = true);
    try {
      final result = await ref
          .read(localBackupsProvider.notifier)
          .exportBackup();
      final plants = _pluralize(result.plantCount, 'plant', 'plants');
      final photos = _pluralize(result.photoCount, 'photo', 'photos');
      final size = formatByteSize(result.byteSize);
      _showSnackBar(
        'Backup saved • $plants, $photos ($size)',
        action: SnackBarAction(
          label: 'Share',
          onPressed: () {
            _handleShareBackup(result.zipFile);
          },
        ),
      );
    } on BackupException catch (e) {
      _showSnackBar(e.message);
    } catch (_) {
      _showSnackBar('Could not export local backup. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _handleImportBackup() async {
    if (_isBusy) return;
    HapticFeedback.selectionClick();
    try {
      final picker = ref.read(backupZipFilePickerProvider);
      final selectedFile = await picker();
      if (selectedFile == null || !mounted) return;
      await _inspectAndConfirmRestore(selectedFile);
    } on BackupException catch (e) {
      _showSnackBar(e.message);
    } catch (_) {
      _showSnackBar('Could not open backup archive.');
    }
  }

  Future<void> _inspectAndConfirmRestore(File zipFile) async {
    if (_isBusy) return;
    setState(() => _isRestoring = true);
    BackupInspection? inspection;
    try {
      inspection = await ref
          .read(localBackupsProvider.notifier)
          .inspectBackup(zipFile);
    } on BackupException catch (e) {
      _showSnackBar(e.message);
      if (mounted) {
        setState(() => _isRestoring = false);
      }
      return;
    } catch (_) {
      _showSnackBar('Selected file is not a valid Leafia backup archive.');
      if (mounted) {
        setState(() => _isRestoring = false);
      }
      return;
    }

    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: context.leafia.surfaceCard,
          shape: RoundedRectangleBorder(borderRadius: LeafiaRadii.borderXl),
          title: const Text(
            'Replace current garden with this backup?',
            style: LeafiaTypography.headlineMd,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
                decoration: BoxDecoration(
                  color: context.leafia.surfaceSubtle,
                  borderRadius: LeafiaRadii.borderMd,
                  border: Border.all(color: context.leafia.outlineSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _InspectionRow(
                      label: 'Exported',
                      value: formatDateTimeShort(inspection!.exportedAt),
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterXs),
                    _InspectionRow(
                      label: 'Plants',
                      value: '${inspection.plantCount}',
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterXs),
                    _InspectionRow(
                      label: 'Photos',
                      value: '${inspection.photoCount}',
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterXs),
                    _InspectionRow(
                      label: 'Archive size',
                      value: formatByteSize(inspection.byteSize),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: LeafiaSpacing.gutterMd),
              const Text(
                'Your current local plants, care schedules, logs, and photos will be replaced with this archive.',
                style: LeafiaTypography.bodySm,
              ),
            ],
          ),
          actions: [
            TextButton(
              key: const ValueKey('cancel-restore-button'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              key: const ValueKey('confirm-restore-button'),
              style: TextButton.styleFrom(
                foregroundColor: context.leafia.terracottaDeep,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Restore Garden'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      if (mounted) {
        setState(() => _isRestoring = false);
      }
      return;
    }

    try {
      final restored = await ref
          .read(localBackupsProvider.notifier)
          .restoreBackup(zipFile);
      final plants = _pluralize(restored.plantCount, 'plant', 'plants');
      final photos = _pluralize(restored.photoCount, 'photo', 'photos');
      _showSnackBar('Garden restored • $plants, $photos');
    } on BackupException catch (e) {
      _showSnackBar(e.message);
    } catch (_) {
      _showSnackBar('Could not restore backup archive.');
    } finally {
      if (mounted) {
        setState(() => _isRestoring = false);
      }
    }
  }

  Future<void> _confirmDeleteBackup(LocalBackupEntry entry) async {
    if (_isBusy) return;
    HapticFeedback.selectionClick();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: context.leafia.surfaceCard,
          shape: RoundedRectangleBorder(borderRadius: LeafiaRadii.borderXl),
          title: const Text(
            'Delete Local Backup?',
            style: LeafiaTypography.headlineMd,
          ),
          content: Text(
            'Remove ${entry.fileName} (${formatByteSize(entry.byteSize)}) from this device? Your active garden will not be changed.',
            style: LeafiaTypography.bodyMd,
          ),
          actions: [
            TextButton(
              key: const ValueKey('cancel-delete-backup-button'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              key: const ValueKey('confirm-delete-backup-button'),
              style: TextButton.styleFrom(
                foregroundColor: context.leafia.terracottaDeep,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await ref
          .read(localBackupsProvider.notifier)
          .deleteBackup(entry.zipFile);
      _showSnackBar('Deleted ${entry.fileName}');
    } catch (_) {
      _showSnackBar('Could not delete backup file.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final backupsAsync = ref.watch(localBackupsProvider);

    return SettingsSectionCard(
      key: const ValueKey('settings-backup-section'),
      icon: Icons.inventory_2_outlined,
      title: 'Local ZIP Backup & Restore',
      subtitle: 'SQLite database + growth photos in one archive',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TactileButton(
            key: const ValueKey('export-backup-button'),
            label: _isExporting
                ? 'Exporting Backup...'
                : 'Export Backup (.zip)',
            icon: Icons.archive_outlined,
            backgroundColor: context.leafia.forestGreen,
            foregroundColor: context.leafia.onForestGreen,
            lipColor: context.leafia.forestGreenLip,
            expand: true,
            onPressed: _isBusy ? null : _handleExportBackup,
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          TactileButton.subtle(
            key: const ValueKey('import-backup-button'),
            label: _isRestoring
                ? 'Checking Backup...'
                : 'Import Backup (.zip)',
            icon: Icons.folder_open_outlined,
            expand: true,
            onPressed: _isBusy ? null : _handleImportBackup,
          ),
          const SizedBox(height: LeafiaSpacing.gutterLg),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Recent Local Backups',
                  style: LeafiaTypography.labelLg,
                ),
              ),
              if (backupsAsync.asData != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LeafiaSpacing.gutterSm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: context.leafia.surfaceSubtle,
                    borderRadius: LeafiaRadii.borderFull,
                  ),
                  child: Text(
                    '${backupsAsync.asData!.value.length}',
                    style: LeafiaTypography.tabular(LeafiaTypography.labelSm),
                  ),
                ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          backupsAsync.when(
            loading: () => Padding(
              padding: EdgeInsets.symmetric(vertical: LeafiaSpacing.gutterLg),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.leafia.forestGreen,
                ),
              ),
            ),
            error: (_, _) => Container(
              padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
              decoration: BoxDecoration(
                color: context.leafia.terracottaTint,
                borderRadius: LeafiaRadii.borderMd,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Local backup storage is currently unavailable.',
                      style: LeafiaTypography.bodySm.copyWith(
                        color: context.leafia.onTerracottaTint,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => ref.invalidate(localBackupsProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
            data: (entries) {
              if (entries.isEmpty) {
                return Container(
                  key: const ValueKey('empty-local-backups'),
                  padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
                  decoration: BoxDecoration(
                    color: context.leafia.surfaceSubtle,
                    borderRadius: LeafiaRadii.borderMd,
                    border: Border.all(color: context.leafia.outlineSubtle),
                  ),
                  child: const Text(
                    'No local backups yet. Export a ZIP archive to keep an offline copy on this device.',
                    style: LeafiaTypography.bodySm,
                  ),
                );
              }

              return Column(
                children: [
                  for (var i = 0; i < entries.length; i++) ...[
                    if (i > 0) const SizedBox(height: LeafiaSpacing.gutterSm),
                    _LocalBackupRow(
                      key: ValueKey('local-backup-item-${entries[i].fileName}'),
                      entry: entries[i],
                      disabled: _isBusy,
                      onShare: () => _handleShareBackup(entries[i].zipFile),
                      onRestore: () =>
                          _inspectAndConfirmRestore(entries[i].zipFile),
                      onDelete: () => _confirmDeleteBackup(entries[i]),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LocalBackupRow extends StatelessWidget {
  const _LocalBackupRow({
    super.key,
    required this.entry,
    required this.disabled,
    required this.onShare,
    required this.onRestore,
    required this.onDelete,
  });

  final LocalBackupEntry entry;
  final bool disabled;
  final VoidCallback onShare;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final subtitle =
        '${formatDateTimeShort(entry.modifiedAt)} • ${formatByteSize(entry.byteSize)}';

    return Container(
      padding: const EdgeInsets.fromLTRB(
        LeafiaSpacing.gutterMd,
        LeafiaSpacing.gutterSm,
        LeafiaSpacing.gutterXs,
        LeafiaSpacing.gutterSm,
      ),
      decoration: BoxDecoration(
        color: context.leafia.surfaceSubtle,
        borderRadius: LeafiaRadii.borderMd,
        border: Border.all(color: context.leafia.outlineSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LeafiaTypography.tabular(LeafiaTypography.labelSm)
                      .copyWith(color: context.leafia.onSurfaceCard),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: LeafiaTypography.tabular(LeafiaTypography.bodySm),
                ),
              ],
            ),
          ),
          const SizedBox(width: LeafiaSpacing.gutterXs),
          Semantics(
            button: true,
            label: 'Share ${entry.fileName}',
            child: IconButton(
              key: ValueKey('backup-share-${entry.fileName}'),
              tooltip: 'Share backup',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(
                Icons.share_outlined,
                size: 20,
                color: context.leafia.forestGreen,
              ),
              onPressed: disabled ? null : onShare,
            ),
          ),
          TactileButton.subtle(
            key: ValueKey('restore-backup-${entry.fileName}'),
            label: 'Restore',
            compact: true,
            onPressed: disabled ? null : onRestore,
          ),
          Semantics(
            button: true,
            label: 'Delete ${entry.fileName}',
            child: IconButton(
              key: ValueKey('delete-backup-${entry.fileName}'),
              tooltip: 'Delete backup',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: context.leafia.terracottaDeep,
              ),
              onPressed: disabled ? null : onDelete,
            ),
          ),
        ],
      ),
    );
  }
}

class _InspectionRow extends StatelessWidget {
  const _InspectionRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(label, style: LeafiaTypography.bodySm),
        ),
        const SizedBox(width: LeafiaSpacing.gutterSm),
        Text(
          value,
          style: LeafiaTypography.tabular(LeafiaTypography.labelSm).copyWith(
            color: context.leafia.onSurfaceCard,
          ),
        ),
      ],
    );
  }
}
