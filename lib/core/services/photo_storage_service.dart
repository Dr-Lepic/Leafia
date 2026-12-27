import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Stores plant cover and growth-journal photos locally inside the app documents
/// directory and returns stable relative paths for SQLite persistence.
class PhotoStorageService {
  PhotoStorageService({
    Future<Directory> Function()? documentsDirectoryProvider,
    this.enableCompression = true,
  }) : _documentsDirectoryProvider =
           documentsDirectoryProvider ?? getApplicationDocumentsDirectory;

  static const String photosSubdir = 'leafia_photos';

  final Future<Directory> Function() _documentsDirectoryProvider;
  final bool enableCompression;

  /// Resolves a stored relative path (or legacy absolute path) to a local [File].
  Future<File> resolveFile(String storedPath) async {
    if (p.isAbsolute(storedPath)) {
      return File(storedPath);
    }
    final docsDir = await _documentsDirectoryProvider();
    return File(p.join(docsDir.path, storedPath));
  }

  /// Synchronously resolves when [baseDirPath] is already known.
  File resolveFileSync(String storedPath, {required String baseDirPath}) {
    if (p.isAbsolute(storedPath)) {
      return File(storedPath);
    }
    return File(p.join(baseDirPath, storedPath));
  }

  /// Saves a source photo from [sourceFile] into `leafia_photos/` as a compressed
  /// JPEG (falling back to raw file copy on unsupported platforms/tests) and
  /// returns the relative path (`leafia_photos/<fileName>.jpg`).
  Future<String> savePhoto(
    File sourceFile, {
    String prefix = 'plant',
    int quality = 82,
  }) async {
    final docsDir = await _documentsDirectoryProvider();
    final photosDir = Directory(p.join(docsDir.path, photosSubdir));
    if (!photosDir.existsSync()) {
      await photosDir.create(recursive: true);
    }

    final fileName =
        '${prefix}_${DateTime.now().microsecondsSinceEpoch}.jpg';
    final targetPath = p.join(photosDir.path, fileName);
    final relativePath = p.posix.join(photosSubdir, fileName);

    if (enableCompression && _supportsNativeCompression()) {
      try {
        final compressed = await FlutterImageCompress.compressAndGetFile(
          sourceFile.path,
          targetPath,
          quality: quality,
          minWidth: 1280,
          minHeight: 1280,
          format: CompressFormat.jpeg,
        );
        if (compressed != null && File(compressed.path).existsSync()) {
          return relativePath;
        }
      } catch (_) {
        // Gracefully fall back to direct copy if platform compressor is unavailable.
      }
    }

    await sourceFile.copy(targetPath);
    return relativePath;
  }

  /// Saves raw bytes into `leafia_photos/` and returns the relative path.
  Future<String> savePhotoBytes(
    Uint8List bytes, {
    String prefix = 'growth',
  }) async {
    final docsDir = await _documentsDirectoryProvider();
    final photosDir = Directory(p.join(docsDir.path, photosSubdir));
    if (!photosDir.existsSync()) {
      await photosDir.create(recursive: true);
    }

    final fileName =
        '${prefix}_${DateTime.now().microsecondsSinceEpoch}.jpg';
    final targetPath = p.join(photosDir.path, fileName);
    await File(targetPath).writeAsBytes(bytes, flush: true);
    return p.posix.join(photosSubdir, fileName);
  }

  /// Deletes a stored local photo if it exists on disk.
  Future<void> deletePhoto(String storedPath) async {
    if (storedPath.trim().isEmpty) return;
    final file = await resolveFile(storedPath);
    if (file.existsSync()) {
      await file.delete();
    }
  }

  bool _supportsNativeCompression() {
    if (kIsWeb) return false;
    return Platform.isAndroid || Platform.isIOS || Platform.isMacOS;
  }
}
