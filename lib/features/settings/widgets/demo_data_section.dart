import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/providers/demo_data_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:material_ui/material_ui.dart';

/// Settings card shown at the end of `SettingsScreen` whenever sample demo data
/// is active, allowing the user to selectively clear only demo records while
/// preserving everything they created themselves.
class DemoDataSection extends ConsumerStatefulWidget {
  const DemoDataSection({super.key});

  @override
  ConsumerState<DemoDataSection> createState() => _DemoDataSectionState();
}

class _DemoDataSectionState extends ConsumerState<DemoDataSection> {
  bool _isClearing = false;

  Future<void> _confirmAndClear(DemoDataStatus status) async {
    if (_isClearing) return;
    HapticFeedback.selectionClick();
    final palette = context.leafia;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final dialogPalette = dialogContext.leafia;
        final preservedNote = status.userPlantCount > 0
            ? 'Your ${status.userPlantCount} ${status.userPlantCount == 1 ? 'plant' : 'plants'} and everything you created while exploring will stay safely untouched.'
            : 'Any plants, cuttings, spaces, logs, or recipes you created yourself will stay untouched.';

        return AlertDialog(
          key: const ValueKey('clear-demo-confirm-dialog'),
          backgroundColor: dialogPalette.surfaceCard,
          shape: RoundedRectangleBorder(
            borderRadius: LeafiaRadii.borderXl,
            side: BorderSide(
              color: dialogPalette.isDark
                  ? dialogPalette.sageBorder
                  : dialogPalette.outlineSubtle,
            ),
          ),
          title: Text(
            'Clear demo data?',
            style: LeafiaTypography.headlineMd.copyWith(
              color: dialogPalette.onSurfaceCard,
            ),
          ),
          content: Text(
            'This removes only the sample garden items (${status.summaryLabel}). $preservedNote',
            style: LeafiaTypography.bodyMd.copyWith(
              color: dialogPalette.onSurfaceSubtle,
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(
            LeafiaSpacing.gutterXl,
            0,
            LeafiaSpacing.gutterXl,
            LeafiaSpacing.gutterLg,
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: TactileButton.subtle(
                    key: const ValueKey('clear-demo-cancel-button'),
                    label: 'Cancel',
                    expand: true,
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                  ),
                ),
                const SizedBox(width: LeafiaSpacing.gutterSm),
                Expanded(
                  child: TactileButton(
                    key: const ValueKey('clear-demo-confirm-button'),
                    label: 'Clear Demo',
                    backgroundColor: dialogPalette.terracottaDeep,
                    foregroundColor: dialogPalette.onTerracottaDeep,
                    lipColor: dialogPalette.terracottaLip,
                    expand: true,
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isClearing = true);
    try {
      final result = await ref.read(demoDataProvider.notifier).clearDemoData();
      if (!mounted) return;
      final message = result.preservedUserPlants > 0
          ? 'Demo data cleared. Your ${result.preservedUserPlants} ${result.preservedUserPlants == 1 ? 'plant' : 'plants'} and records were kept.'
          : 'Demo data cleared. Ready to start your own garden!';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: palette.forestGreen,
            content: Text(
              message,
              style: LeafiaTypography.bodyMd.copyWith(
                color: palette.onForestGreen,
              ),
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isClearing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final status =
        ref.watch(demoDataProvider).asData?.value ?? DemoDataStatus.none;
    if (!status.hasDemoData) {
      return const SizedBox.shrink();
    }

    final palette = context.leafia;
    final bodyCopy = status.userPlantCount > 0
        ? 'Clears only the sample garden items. Your ${status.userPlantCount} ${status.userPlantCount == 1 ? 'plant' : 'plants'} and everything you created stay untouched.'
        : 'Removes the sample plants, cuttings, spaces, and starter recipes so you can start your own garden fresh. Anything you add yourself stays safe.';

    return Padding(
      padding: const EdgeInsets.only(top: LeafiaSpacing.gutterLg),
      child: Container(
        key: const ValueKey('settings-demo-data-section'),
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
                    color: palette.terracottaTint,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.auto_awesome_outlined,
                    size: 20,
                    color: palette.onTerracottaTint,
                  ),
                ),
                const SizedBox(width: LeafiaSpacing.gutterMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sample Demo Data',
                        style: LeafiaTypography.titleMd.copyWith(
                          color: palette.onSurfaceCard,
                        ),
                      ),
                      Text(
                        status.summaryLabel,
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
            const SizedBox(height: LeafiaSpacing.gutterMd),
            Text(
              bodyCopy,
              style: LeafiaTypography.bodySm.copyWith(
                color: palette.onSurfaceSubtle,
              ),
            ),
            const SizedBox(height: LeafiaSpacing.gutterMd),
            TactileButton(
              key: const ValueKey('settings-clear-demo-button'),
              label: _isClearing ? 'Clearing Demo Data…' : 'Clear Demo Data',
              icon: Icons.delete_sweep_outlined,
              backgroundColor: palette.terracottaDeep,
              foregroundColor: palette.onTerracottaDeep,
              lipColor: palette.terracottaLip,
              expand: true,
              onPressed: _isClearing ? null : () => _confirmAndClear(status),
            ),
          ],
        ),
      ),
    );
  }
}
