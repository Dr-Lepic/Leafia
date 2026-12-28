import 'package:leafia/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Prompts the user before discarding unsaved form edits.
///
/// Returns `true` when the user confirms they want to discard changes,
/// or `false` if they cancel or dismiss the dialog.
Future<bool> confirmDiscardUnsavedChanges(
  BuildContext context, {
  String title = 'Discard unsaved changes?',
  String message =
      'Your edits have not been saved yet. If you leave now, they will be lost.',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final palette = dialogContext.leafia;
      return AlertDialog(
        backgroundColor: palette.surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: LeafiaRadii.borderXl),
        title: Text(
          title,
          style: LeafiaTypography.headlineMd.copyWith(
            color: palette.onSurfaceCard,
          ),
        ),
        content: Text(
          message,
          style: LeafiaTypography.bodyMd.copyWith(
            color: palette.onSurfaceSubtle,
          ),
        ),
        actions: [
          TextButton(
            key: const ValueKey('unsaved-keep-editing-button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Keep Editing',
              style: LeafiaTypography.labelLg.copyWith(
                color: palette.forestGreen,
              ),
            ),
          ),
          TextButton(
            key: const ValueKey('unsaved-discard-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Discard',
              style: LeafiaTypography.labelLg.copyWith(
                color: palette.terracottaDeep,
              ),
            ),
          ),
        ],
      );
    },
  );
  return result == true;
}
