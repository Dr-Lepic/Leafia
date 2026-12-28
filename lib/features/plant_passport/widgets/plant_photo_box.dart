import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/photo_storage_service.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// Displays a stored plant/growth photo (supporting both absolute paths and
/// app-relative `PhotoStorageService` paths) with a graceful botanical fallback.
class PlantPhotoBox extends ConsumerStatefulWidget {
  const PlantPhotoBox({
    super.key,
    required this.photoPath,
    this.fit = BoxFit.cover,
    this.fallbackColor,
    this.fallbackIconColor,
    this.fallbackIconSize = 36,
    this.fallbackLabel,
    this.cacheWidth,
  });

  final String? photoPath;
  final BoxFit fit;
  final Color? fallbackColor;
  final Color? fallbackIconColor;
  final double fallbackIconSize;
  final String? fallbackLabel;
  final int? cacheWidth;

  @override
  ConsumerState<PlantPhotoBox> createState() => _PlantPhotoBoxState();
}

class _PlantPhotoBoxState extends ConsumerState<PlantPhotoBox> {
  Future<File?>? _resolvedFileFuture;

  @override
  void initState() {
    super.initState();
    _resolvePhoto();
  }

  @override
  void didUpdateWidget(covariant PlantPhotoBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoPath != widget.photoPath) {
      _resolvePhoto();
    }
  }

  void _resolvePhoto() {
    final raw = widget.photoPath?.trim();
    if (raw == null || raw.isEmpty) {
      _resolvedFileFuture = null;
      return;
    }
    final storage = ref.read(photoStorageServiceProvider);
    _resolvedFileFuture = _loadFile(raw, storage);
  }

  Future<File?> _loadFile(String raw, PhotoStorageService storage) async {
    try {
      final file = p.isAbsolute(raw)
          ? File(raw)
          : await storage.resolveFile(raw);
      return await file.exists() ? file : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final future = _resolvedFileFuture;
    if (future == null) {
      return _buildFallback();
    }

    return FutureBuilder<File?>(
      future: future,
      builder: (context, snapshot) {
        final file = snapshot.data;
        if (file != null) {
          return Image.file(
            file,
            fit: widget.fit,
            cacheWidth: widget.cacheWidth,
            errorBuilder: (_, _, _) => _buildFallback(),
          );
        }
        return _buildFallback();
      },
    );
  }

  Widget _buildFallback() {
    final palette = context.leafia;
    final bgColor = widget.fallbackColor ?? palette.sageTint;
    final iconColor = widget.fallbackIconColor ?? palette.forestGreen;
    return Container(
      color: bgColor,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_florist_rounded,
            size: widget.fallbackIconSize,
            color: iconColor.withValues(alpha: 0.72),
          ),
          if (widget.fallbackLabel != null) ...[
            const SizedBox(height: LeafiaSpacing.gutterXs),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: LeafiaSpacing.gutterSm,
              ),
              child: Text(
                widget.fallbackLabel!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LeafiaTypography.labelSm.copyWith(color: iconColor),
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
