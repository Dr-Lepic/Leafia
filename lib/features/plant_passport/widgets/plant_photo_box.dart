import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// Displays a stored plant/growth photo (supporting both absolute paths and
/// app-relative `PhotoStorageService` paths) with a graceful botanical fallback.
class PlantPhotoBox extends ConsumerWidget {
  const PlantPhotoBox({
    super.key,
    required this.photoPath,
    this.fit = BoxFit.cover,
    this.fallbackColor = LeafiaColors.sageTint,
    this.fallbackIconColor = LeafiaColors.forestGreen,
    this.fallbackIconSize = 36,
    this.fallbackLabel,
  });

  final String? photoPath;
  final BoxFit fit;
  final Color fallbackColor;
  final Color fallbackIconColor;
  final double fallbackIconSize;
  final String? fallbackLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final raw = photoPath?.trim();
    if (raw == null || raw.isEmpty) {
      return _buildFallback();
    }

    if (p.isAbsolute(raw)) {
      final file = File(raw);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: fit,
          errorBuilder: (_, _, _) => _buildFallback(),
        );
      }
      return _buildFallback();
    }

    final storage = ref.read(photoStorageServiceProvider);
    return FutureBuilder<File?>(
      future: storage.resolveFile(raw).then<File?>((file) {
        return file.existsSync() ? file : null;
      }).catchError((_) => null),
      builder: (context, snapshot) {
        final file = snapshot.data;
        if (file != null) {
          return Image.file(
            file,
            fit: fit,
            errorBuilder: (_, _, _) => _buildFallback(),
          );
        }
        return _buildFallback();
      },
    );
  }

  Widget _buildFallback() {
    return Container(
      color: fallbackColor,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_florist_rounded,
            size: fallbackIconSize,
            color: fallbackIconColor.withValues(alpha: 0.72),
          ),
          if (fallbackLabel != null) ...[
            const SizedBox(height: LeafiaSpacing.gutterXs),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: LeafiaSpacing.gutterSm,
              ),
              child: Text(
                fallbackLabel!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LeafiaTypography.labelSm.copyWith(
                  color: fallbackIconColor,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Formats short month names (`Jan`..`Dec`) without external intl dependency.
const List<String> leafiaShortMonths = [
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

String formatShortMonthDay(DateTime date) {
  final month = leafiaShortMonths[(date.month - 1).clamp(0, 11)];
  return '$month ${date.day}';
}

String formatShortMonth(DateTime date) {
  return leafiaShortMonths[(date.month - 1).clamp(0, 11)];
}
