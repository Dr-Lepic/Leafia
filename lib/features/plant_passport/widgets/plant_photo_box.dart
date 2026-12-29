import 'dart:collection';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/photo_storage_service.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// Bounded LRU cache mapping stored photo paths to verified local [File]s so
/// scrolling large plant grids avoids repeated async `file.exists()` disk I/O.
class _ResolvedPhotoCache {
  static const int _maxEntries = 128;
  static final LinkedHashMap<String, File> _entries =
      LinkedHashMap<String, File>();

  static File? get(String key) {
    final existing = _entries.remove(key);
    if (existing != null) {
      _entries[key] = existing;
    }
    return existing;
  }

  static void put(String key, File file) {
    _entries.remove(key);
    _entries[key] = file;
    while (_entries.length > _maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }

  static void evict(String key) {
    _entries.remove(key);
  }

  static void clear() {
    _entries.clear();
  }
}

/// Displays a stored plant/growth photo (supporting both absolute paths and
/// app-relative `PhotoStorageService` paths) with a bundled species reference
/// asset fallback (`fallbackAssetPath`) and a graceful botanical icon fallback.
class PlantPhotoBox extends ConsumerStatefulWidget {
  const PlantPhotoBox({
    super.key,
    required this.photoPath,
    this.fallbackAssetPath,
    this.fit = BoxFit.cover,
    this.fallbackColor,
    this.fallbackIconColor,
    this.fallbackIconSize = 36,
    this.fallbackLabel,
    this.cacheWidth,
  });

  final String? photoPath;
  final String? fallbackAssetPath;
  final BoxFit fit;
  final Color? fallbackColor;
  final Color? fallbackIconColor;
  final double fallbackIconSize;
  final String? fallbackLabel;
  final int? cacheWidth;

  /// Clears the in-memory resolved photo path cache (e.g., after backup restore).
  static void clearResolvedCache() => _ResolvedPhotoCache.clear();

  @override
  ConsumerState<PlantPhotoBox> createState() => _PlantPhotoBoxState();
}

class _PlantPhotoBoxState extends ConsumerState<PlantPhotoBox> {
  Future<File?>? _resolvedFileFuture;
  File? _cachedFile;
  String? _cacheKey;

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
      _cacheKey = null;
      _cachedFile = null;
      _resolvedFileFuture = null;
      return;
    }
    _cacheKey = raw;
    final hit = _ResolvedPhotoCache.get(raw);
    if (hit != null) {
      _cachedFile = hit;
      _resolvedFileFuture = null;
      return;
    }
    _cachedFile = null;
    final storage = ref.read(photoStorageServiceProvider);
    _resolvedFileFuture = _loadFile(raw, storage);
  }

  Future<File?> _loadFile(String raw, PhotoStorageService storage) async {
    try {
      final file = p.isAbsolute(raw)
          ? File(raw)
          : await storage.resolveFile(raw);
      if (await file.exists()) {
        _ResolvedPhotoCache.put(raw, file);
        return file;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Widget _buildImage(File file) {
    final explicitWidth = widget.cacheWidth;
    if (explicitWidth != null) {
      return Image.file(
        file,
        fit: widget.fit,
        cacheWidth: explicitWidth,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) {
          if (_cacheKey != null) _ResolvedPhotoCache.evict(_cacheKey!);
          return _buildFallback();
        },
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final computedWidth = constraints.hasBoundedWidth &&
                constraints.maxWidth.isFinite &&
                constraints.maxWidth > 0
            ? (constraints.maxWidth * dpr).round().clamp(120, 1280)
            : (420 * dpr).round().clamp(240, 1280);
        return Image.file(
          file,
          fit: widget.fit,
          cacheWidth: computedWidth,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) {
            if (_cacheKey != null) _ResolvedPhotoCache.evict(_cacheKey!);
            return _buildFallback();
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_cachedFile != null) {
      return _buildImage(_cachedFile!);
    }
    final future = _resolvedFileFuture;
    if (future == null) {
      return _buildFallback();
    }

    return FutureBuilder<File?>(
      future: future,
      builder: (context, snapshot) {
        final file = snapshot.data;
        if (file != null) {
          return _buildImage(file);
        }
        return _buildFallback();
      },
    );
  }

  Widget _buildFallback() {
    final assetPath = widget.fallbackAssetPath?.trim();
    if (assetPath != null && assetPath.isNotEmpty) {
      return _buildAssetFallback(assetPath);
    }
    return _buildIconFallback();
  }

  Widget _buildAssetFallback(String assetPath) {
    final explicitWidth = widget.cacheWidth;
    if (explicitWidth != null) {
      return Image.asset(
        assetPath,
        fit: widget.fit,
        cacheWidth: explicitWidth,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _buildIconFallback(),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final computedWidth = constraints.hasBoundedWidth &&
                constraints.maxWidth.isFinite &&
                constraints.maxWidth > 0
            ? (constraints.maxWidth * dpr).round().clamp(120, 1024)
            : (420 * dpr).round().clamp(240, 1024);
        return Image.asset(
          assetPath,
          fit: widget.fit,
          cacheWidth: computedWidth,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => _buildIconFallback(),
        );
      },
    );
  }

  Widget _buildIconFallback() {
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

/// Pure `StatelessWidget` displaying a bundled offline species reference photo
/// (`assets/plants/<species_key>.webp`) with DPR-scaled decoding and a warm
/// botanical icon fallback — requires no `ProviderScope`.
class SpeciesReferencePhoto extends StatelessWidget {
  const SpeciesReferencePhoto({
    super.key,
    required this.assetPath,
    this.fit = BoxFit.cover,
    this.cacheWidth,
    this.fallbackColor,
    this.fallbackIconColor,
    this.fallbackIconSize = 24,
  });

  final String? assetPath;
  final BoxFit fit;
  final int? cacheWidth;
  final Color? fallbackColor;
  final Color? fallbackIconColor;
  final double fallbackIconSize;

  @override
  Widget build(BuildContext context) {
    final trimmed = assetPath?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return _buildFallback(context);
    }

    final explicitWidth = cacheWidth;
    if (explicitWidth != null) {
      return Image.asset(
        trimmed,
        fit: fit,
        cacheWidth: explicitWidth,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _buildFallback(context),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final computedWidth = constraints.hasBoundedWidth &&
                constraints.maxWidth.isFinite &&
                constraints.maxWidth > 0
            ? (constraints.maxWidth * dpr).round().clamp(120, 1024)
            : (420 * dpr).round().clamp(240, 1024);
        return Image.asset(
          trimmed,
          fit: fit,
          cacheWidth: computedWidth,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => _buildFallback(context),
        );
      },
    );
  }

  Widget _buildFallback(BuildContext context) {
    final palette = context.leafia;
    final bgColor = fallbackColor ?? palette.sageTint;
    final iconColor = fallbackIconColor ?? palette.forestGreen;
    return Container(
      color: bgColor,
      alignment: Alignment.center,
      child: Icon(
        Icons.local_florist_rounded,
        size: fallbackIconSize,
        color: iconColor.withValues(alpha: 0.72),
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
