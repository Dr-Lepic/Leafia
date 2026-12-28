import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:leafia/core/constants/app_version.dart';
import 'package:leafia/core/services/photo_storage_service.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Result returned after creating a local ZIP backup archive.
class BackupExportResult {
  const BackupExportResult({
    required this.zipFile,
    required this.byteSize,
    required this.plantCount,
    required this.photoCount,
    required this.exportedAt,
  });

  final File zipFile;
  final int byteSize;
  final int plantCount;
  final int photoCount;
  final DateTime exportedAt;
}

/// Validated metadata inspected from a Leafia ZIP backup archive.
class BackupInspection {
  const BackupInspection({
    required this.zipFile,
    required this.formatVersion,
    required this.schemaVersion,
    required this.exportedAt,
    required this.plantCount,
    required this.photoCount,
    required this.byteSize,
    required this.appVersion,
  });

  final File zipFile;
  final int formatVersion;
  final int schemaVersion;
  final DateTime exportedAt;
  final int plantCount;
  final int photoCount;
  final int byteSize;
  final String appVersion;
}

/// User-facing exception thrown when a backup archive is invalid, corrupt, or unsafe.
class BackupException implements Exception {
  const BackupException(this.message);

  final String message;

  @override
  String toString() => 'BackupException: $message';
}

/// Metadata for a backup ZIP stored inside the app's local backups directory.
class LocalBackupEntry {
  const LocalBackupEntry({
    required this.zipFile,
    required this.fileName,
    required this.modifiedAt,
    required this.byteSize,
  });

  final File zipFile;
  final String fileName;
  final DateTime modifiedAt;
  final int byteSize;
}

/// Exports, validates, restores, and manages offline local ZIP backups containing
/// the Drift SQLite database snapshot and `leafia_photos/` assets.
///
/// By default, `drift_flutter`'s `driftDatabase(name: 'leafia_db')` stores the
/// SQLite file at `<getApplicationDocumentsDirectory()>/leafia_db.sqlite` on
/// Android, iOS, macOS, Linux, and Windows.
class BackupService {
  BackupService({
    Future<Directory> Function()? documentsDirectoryProvider,
    this._databaseFileResolver,
    this._snapshotWriter,
    this.databaseFileName = databaseEntryName,
    DateTime Function()? clock,
  }) : _documentsDirectoryProvider =
           documentsDirectoryProvider ?? getApplicationDocumentsDirectory,
       _clock = clock ?? DateTime.now;

  static const int formatVersion = 1;
  static const String backupsSubdir = 'leafia_backups';
  static const String manifestEntryName = 'manifest.json';
  static const String databaseEntryName = 'leafia_db.sqlite';
  static const String photosDirPrefix = '${PhotoStorageService.photosSubdir}/';

  static final List<int> _sqliteMagicHeader = utf8.encode(
    'SQLite format 3\u0000',
  );
  static final RegExp _windowsDrivePrefix = RegExp(r'^[A-Za-z]:');

  final Future<Directory> Function() _documentsDirectoryProvider;
  final Future<File> Function()? _databaseFileResolver;
  final Future<void> Function(AppDatabase db, File targetFile)? _snapshotWriter;
  final String databaseFileName;
  final DateTime Function() _clock;

  /// Resolves the live SQLite database file path used by Drift.
  Future<File> resolveDatabaseFile() async {
    final customResolver = _databaseFileResolver;
    if (customResolver != null) {
      return customResolver();
    }
    final docsDir = await _documentsDirectoryProvider();
    return File(p.join(docsDir.path, databaseFileName));
  }

  /// Resolves the directory where local backup ZIP archives are stored.
  Future<Directory> resolveBackupsDirectory() async {
    final docsDir = await _documentsDirectoryProvider();
    return Directory(p.join(docsDir.path, backupsSubdir));
  }

  /// Creates a validated ZIP backup containing `manifest.json`, a consistent
  /// SQLite snapshot (`leafia_db.sqlite`), and all photos in `leafia_photos/`.
  Future<BackupExportResult> exportBackup({
    required AppDatabase db,
    String? destinationPath,
    String appVersion = AppVersion.versionName,
  }) async {
    final exportedAt = _clock();
    final docsDir = await _documentsDirectoryProvider();
    final plantCount = (await db.select(db.plants).get()).length;

    final tempExportDir = await Directory.systemTemp.createTemp(
      'leafia_backup_export_',
    );
    try {
      final tempSnapshotFile = File(
        p.join(tempExportDir.path, databaseEntryName),
      );
      await _writeDatabaseSnapshot(db, tempSnapshotFile);

      if (!tempSnapshotFile.existsSync()) {
        throw const BackupException(
          'Failed to create SQLite database snapshot for backup.',
        );
      }
      final dbBytes = await tempSnapshotFile.readAsBytes();
      if (!_hasValidSqliteHeader(dbBytes)) {
        throw const BackupException(
          'Database snapshot failed SQLite integrity check.',
        );
      }

      final photoEntries = await _collectPhotoEntries(docsDir);
      final photoCount = photoEntries.length;

      final manifest = <String, Object?>{
        'formatVersion': formatVersion,
        'appVersion': appVersion,
        'schemaVersion': db.schemaVersion,
        'exportedAt': exportedAt.toIso8601String(),
        'plantCount': plantCount,
        'photoCount': photoCount,
      };
      final manifestBytes = utf8.encode(
        const JsonEncoder.withIndent('  ').convert(manifest),
      );

      final archive = Archive()
        ..addFile(ArchiveFile.bytes(manifestEntryName, manifestBytes))
        ..addFile(ArchiveFile.bytes(databaseEntryName, dbBytes));

      for (final photo in photoEntries) {
        final photoBytes = await photo.file.readAsBytes();
        archive.addFile(ArchiveFile.bytes(photo.archivePath, photoBytes));
      }

      final zipBytes = ZipEncoder().encode(archive);

      final targetFile = destinationPath != null
          ? File(destinationPath)
          : File(
              p.join(
                (await resolveBackupsDirectory()).path,
                _formatBackupFileName(exportedAt),
              ),
            );
      await targetFile.parent.create(recursive: true);

      final tempZipFile = File('${targetFile.path}.tmp');
      try {
        await tempZipFile.writeAsBytes(zipBytes, flush: true);
        if (targetFile.existsSync()) {
          await targetFile.delete();
        }
        await tempZipFile.rename(targetFile.path);
      } catch (_) {
        if (tempZipFile.existsSync()) {
          await tempZipFile.delete();
        }
        await targetFile.writeAsBytes(zipBytes, flush: true);
      }

      return BackupExportResult(
        zipFile: targetFile,
        byteSize: zipBytes.length,
        plantCount: plantCount,
        photoCount: photoCount,
        exportedAt: exportedAt,
      );
    } finally {
      if (tempExportDir.existsSync()) {
        await tempExportDir.delete(recursive: true);
      }
    }
  }

  /// Validates [zipFile] structure, security constraints, manifest metadata, and
  /// SQLite file header without modifying any live files.
  Future<BackupInspection> inspectBackup(File zipFile) async {
    final decoded = await _inspectAndDecode(zipFile);
    return decoded.inspection;
  }

  /// Restores a previously exported Leafia ZIP backup.
  ///
  /// Validation and extraction into a temporary staging directory complete
  /// before [closeCurrentDatabase] is invoked, preventing corrupt archives from
  /// damaging live data.
  Future<BackupInspection> restoreBackup({
    required File zipFile,
    required Future<void> Function() closeCurrentDatabase,
    Future<void> Function()? onRestored,
  }) async {
    final decoded = await _inspectAndDecode(zipFile);

    final stagingDir = await Directory.systemTemp.createTemp(
      'leafia_backup_restore_',
    );
    try {
      final stagedDbFile = File(p.join(stagingDir.path, databaseEntryName));
      await stagedDbFile.writeAsBytes(decoded.databaseBytes, flush: true);

      final stagedPhotosDir = Directory(
        p.join(stagingDir.path, PhotoStorageService.photosSubdir),
      );
      await stagedPhotosDir.create(recursive: true);

      for (final photoEntry in decoded.photoEntries) {
        final relativePosix = photoEntry.name.substring(photosDirPrefix.length);
        final segments = relativePosix.split('/');
        if (segments.isEmpty ||
            segments.any((s) => s.isEmpty || s == '.' || s == '..')) {
          throw const BackupException(
            'Backup archive contains unsafe file paths.',
          );
        }

        final targetPhotoFile = File(
          p.joinAll([stagedPhotosDir.path, ...segments]),
        );
        if (!p.isWithin(stagedPhotosDir.path, targetPhotoFile.path)) {
          throw const BackupException(
            'Backup archive contains unsafe file paths.',
          );
        }

        await targetPhotoFile.parent.create(recursive: true);
        await targetPhotoFile.writeAsBytes(photoEntry.content, flush: true);
      }

      // Only close the live database once validation and staging have succeeded.
      await closeCurrentDatabase();

      await _replaceLiveDatabase(stagedDbFile);
      await _replaceLivePhotosDirectory(stagedPhotosDir);
    } finally {
      if (stagingDir.existsSync()) {
        await stagingDir.delete(recursive: true);
      }
    }

    await onRestored?.call();
    return decoded.inspection;
  }

  /// Lists local backup `.zip` files from `<docsDir>/leafia_backups/`, sorted
  /// newest-first.
  Future<List<LocalBackupEntry>> listLocalBackups() async {
    final backupsDir = await resolveBackupsDirectory();
    if (!backupsDir.existsSync()) {
      return const [];
    }

    final entries = <LocalBackupEntry>[];
    await for (final entity in backupsDir.list(followLinks: false)) {
      if (entity is! File) continue;
      final fileName = p.basename(entity.path);
      if (fileName.startsWith('.') || !fileName.toLowerCase().endsWith('.zip')) {
        continue;
      }
      final stat = await entity.stat();
      entries.add(
        LocalBackupEntry(
          zipFile: entity,
          fileName: fileName,
          modifiedAt: stat.modified,
          byteSize: stat.size,
        ),
      );
    }

    entries.sort((a, b) {
      final byModified = b.modifiedAt.compareTo(a.modifiedAt);
      if (byModified != 0) return byModified;
      return b.fileName.compareTo(a.fileName);
    });
    return entries;
  }

  /// Deletes a local backup archive file if it exists.
  Future<void> deleteLocalBackup(File zipFile) async {
    if (zipFile.existsSync()) {
      await zipFile.delete();
    }
  }

  Future<void> _writeDatabaseSnapshot(
    AppDatabase db,
    File targetFile,
  ) async {
    final customWriter = _snapshotWriter;
    if (customWriter != null) {
      await customWriter(db, targetFile);
      return;
    }

    final escapedPath = targetFile.path.replaceAll("'", "''");
    try {
      await db.customStatement("VACUUM INTO '$escapedPath'");
      if (targetFile.existsSync() && await targetFile.length() > 0) {
        return;
      }
    } catch (_) {
      if (targetFile.existsSync()) {
        await targetFile.delete();
      }
    }

    final liveDbFile = await resolveDatabaseFile();
    if (!liveDbFile.existsSync()) {
      throw const BackupException(
        'Could not locate SQLite database file to back up.',
      );
    }
    await liveDbFile.copy(targetFile.path);
  }

  Future<List<_ExportPhotoEntry>> _collectPhotoEntries(
    Directory docsDir,
  ) async {
    final photosDir = Directory(
      p.join(docsDir.path, PhotoStorageService.photosSubdir),
    );
    if (!photosDir.existsSync()) {
      return const [];
    }

    final entries = <_ExportPhotoEntry>[];
    await for (final entity in photosDir.list(
      recursive: true,
      followLinks: false,
    )) {
      if (entity is! File) continue;
      final relative = p.relative(entity.path, from: photosDir.path);
      final segments = p.split(relative);
      if (segments.isEmpty ||
          segments.any((segment) => segment.isEmpty || segment.startsWith('.'))) {
        continue;
      }
      final archivePath = '$photosDirPrefix${p.posix.joinAll(segments)}';
      entries.add(_ExportPhotoEntry(file: entity, archivePath: archivePath));
    }

    entries.sort((a, b) => a.archivePath.compareTo(b.archivePath));
    return entries;
  }

  static const int maxArchiveFileBytes = 250 * 1024 * 1024;
  static const int maxArchiveEntryCount = 2500;
  static const int maxManifestBytes = 256 * 1024;

  Future<_DecodedBackup> _inspectAndDecode(File zipFile) async {
    if (!zipFile.existsSync()) {
      throw const BackupException('Backup file does not exist.');
    }

    final int fileLength;
    try {
      fileLength = await zipFile.length();
    } catch (_) {
      throw const BackupException('Could not read the selected backup file.');
    }

    if (fileLength <= 0) {
      throw const BackupException('Backup archive is empty or corrupted.');
    }
    if (fileLength > maxArchiveFileBytes) {
      throw const BackupException(
        'Backup archive exceeds the maximum supported size (250 MB).',
      );
    }

    final Uint8List rawBytes;
    try {
      rawBytes = await zipFile.readAsBytes();
    } catch (_) {
      throw const BackupException('Could not read the selected backup file.');
    }

    if (rawBytes.isEmpty) {
      throw const BackupException('Backup archive is empty or corrupted.');
    }

    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(rawBytes, verify: true);
    } catch (_) {
      throw const BackupException(
        'Backup archive is corrupted or not a valid ZIP file.',
      );
    }

    if (archive.files.isEmpty) {
      throw const BackupException('Backup archive is empty.');
    }
    if (archive.files.length > maxArchiveEntryCount) {
      throw const BackupException(
        'Backup archive contains too many entries to restore safely.',
      );
    }

    ArchiveFile? manifestEntry;
    ArchiveFile? databaseEntry;
    final photoEntries = <ArchiveFile>[];

    for (final entry in archive.files) {
      _validateArchiveEntryPath(entry);

      if (!entry.isFile) continue;

      if (entry.name == manifestEntryName) {
        manifestEntry = entry;
      } else if (entry.name == databaseEntryName) {
        databaseEntry = entry;
      } else if (entry.name.startsWith(photosDirPrefix) &&
          entry.name.length > photosDirPrefix.length) {
        photoEntries.add(entry);
      }
    }

    if (manifestEntry == null) {
      throw const BackupException('Backup archive is missing manifest.json.');
    }

    final Map<String, dynamic> manifestJson;
    try {
      final manifestBytes = manifestEntry.content;
      if (manifestBytes.length > maxManifestBytes) {
        throw const FormatException('Manifest exceeds maximum allowed size.');
      }
      final decodedJson = jsonDecode(utf8.decode(manifestBytes));
      if (decodedJson is! Map<String, dynamic>) {
        throw const FormatException('Manifest root must be a JSON object.');
      }
      manifestJson = decodedJson;
    } catch (_) {
      throw const BackupException('Backup manifest.json is invalid JSON.');
    }

    final rawFormatVersion = manifestJson['formatVersion'];
    if (rawFormatVersion is! int || rawFormatVersion != formatVersion) {
      throw BackupException(
        'Unsupported backup format version: ${rawFormatVersion ?? 'missing'}.',
      );
    }

    final rawSchemaVersion = manifestJson['schemaVersion'];
    if (rawSchemaVersion is! int || rawSchemaVersion < 1) {
      throw const BackupException(
        'Backup manifest has an invalid database schema version.',
      );
    }

    final rawExportedAt = manifestJson['exportedAt'];
    final exportedAt = rawExportedAt is String
        ? DateTime.tryParse(rawExportedAt)
        : null;
    if (exportedAt == null) {
      throw const BackupException(
        'Backup manifest has an invalid export timestamp.',
      );
    }

    final rawPlantCount = manifestJson['plantCount'];
    if (rawPlantCount is! int || rawPlantCount < 0) {
      throw const BackupException(
        'Backup manifest has an invalid plant count.',
      );
    }

    final rawPhotoCount = manifestJson['photoCount'];
    if (rawPhotoCount is! int || rawPhotoCount < 0) {
      throw const BackupException(
        'Backup manifest has an invalid photo count.',
      );
    }

    final rawAppVersion = manifestJson['appVersion'];
    final appVersion = rawAppVersion is String && rawAppVersion.trim().isNotEmpty
        ? rawAppVersion.trim()
        : 'unknown';

    if (databaseEntry == null) {
      throw const BackupException(
        'Backup archive is missing leafia_db.sqlite.',
      );
    }

    final Uint8List databaseBytes;
    try {
      databaseBytes = databaseEntry.content;
    } catch (_) {
      throw const BackupException(
        'Backup database file is corrupted or unreadable.',
      );
    }
    if (databaseBytes.isEmpty || !_hasValidSqliteHeader(databaseBytes)) {
      throw const BackupException(
        'Backup database file is corrupted or not a valid SQLite database.',
      );
    }

    final inspection = BackupInspection(
      zipFile: zipFile,
      formatVersion: rawFormatVersion,
      schemaVersion: rawSchemaVersion,
      exportedAt: exportedAt,
      plantCount: rawPlantCount,
      photoCount: rawPhotoCount,
      byteSize: rawBytes.length,
      appVersion: appVersion,
    );

    return _DecodedBackup(
      inspection: inspection,
      databaseBytes: databaseBytes,
      photoEntries: photoEntries,
    );
  }

  void _validateArchiveEntryPath(ArchiveFile entry) {
    if (entry.isSymbolicLink) {
      throw const BackupException('Backup archive contains unsafe file paths.');
    }

    final rawName = entry.name;
    if (rawName.isEmpty ||
        rawName.contains('\u0000') ||
        rawName.contains('\\') ||
        rawName.startsWith('/') ||
        _windowsDrivePrefix.hasMatch(rawName)) {
      throw const BackupException('Backup archive contains unsafe file paths.');
    }

    final trimmed = entry.isDirectory && rawName.endsWith('/')
        ? rawName.substring(0, rawName.length - 1)
        : rawName;
    if (trimmed.isEmpty) {
      throw const BackupException('Backup archive contains unsafe file paths.');
    }

    final segments = trimmed.split('/');
    if (segments.any((s) => s.isEmpty || s == '.' || s == '..')) {
      throw const BackupException('Backup archive contains unsafe file paths.');
    }

    final normalized = p.posix.normalize(trimmed);
    if (normalized.isEmpty ||
        normalized == '.' ||
        normalized == '..' ||
        normalized.startsWith('/') ||
        normalized.startsWith('../') ||
        !p.posix.isWithin('/safe_root', p.posix.normalize('/safe_root/$trimmed'))) {
      throw const BackupException('Backup archive contains unsafe file paths.');
    }
  }

  bool _hasValidSqliteHeader(List<int> bytes) {
    if (bytes.length < _sqliteMagicHeader.length) {
      return false;
    }
    for (var i = 0; i < _sqliteMagicHeader.length; i++) {
      if (bytes[i] != _sqliteMagicHeader[i]) {
        return false;
      }
    }
    return true;
  }

  Future<void> _replaceLiveDatabase(File stagedDbFile) async {
    final liveDbFile = await resolveDatabaseFile();
    await liveDbFile.parent.create(recursive: true);

    for (final suffix in const ['-wal', '-shm', '-journal']) {
      final sidecar = File('${liveDbFile.path}$suffix');
      if (sidecar.existsSync()) {
        await sidecar.delete();
      }
    }

    final tempTarget = File('${liveDbFile.path}.restore_tmp');
    try {
      await stagedDbFile.copy(tempTarget.path);
      if (liveDbFile.existsSync()) {
        await liveDbFile.delete();
      }
      await tempTarget.rename(liveDbFile.path);
    } catch (_) {
      if (tempTarget.existsSync()) {
        await tempTarget.delete();
      }
      rethrow;
    }
  }

  Future<void> _replaceLivePhotosDirectory(Directory stagedPhotosDir) async {
    final docsDir = await _documentsDirectoryProvider();
    final livePhotosDir = Directory(
      p.join(docsDir.path, PhotoStorageService.photosSubdir),
    );
    final tempPhotosDir = Directory(
      p.join(
        docsDir.path,
        '${PhotoStorageService.photosSubdir}.restore_tmp_${_clock().microsecondsSinceEpoch}',
      ),
    );

    try {
      await tempPhotosDir.create(recursive: true);
      await _copyDirectoryContents(stagedPhotosDir, tempPhotosDir);

      if (livePhotosDir.existsSync()) {
        await livePhotosDir.delete(recursive: true);
      }
      await tempPhotosDir.rename(livePhotosDir.path);
    } catch (_) {
      if (tempPhotosDir.existsSync()) {
        await tempPhotosDir.delete(recursive: true);
      }
      rethrow;
    }
  }

  Future<void> _copyDirectoryContents(
    Directory sourceDir,
    Directory targetDir,
  ) async {
    if (!sourceDir.existsSync()) return;
    await for (final entity in sourceDir.list(
      recursive: true,
      followLinks: false,
    )) {
      if (entity is! File) continue;
      final relative = p.relative(entity.path, from: sourceDir.path);
      final destination = File(p.join(targetDir.path, relative));
      await destination.parent.create(recursive: true);
      await entity.copy(destination.path);
    }
  }

  String _formatBackupFileName(DateTime timestamp) {
    final yyyy = timestamp.year.toString().padLeft(4, '0');
    final mm = timestamp.month.toString().padLeft(2, '0');
    final dd = timestamp.day.toString().padLeft(2, '0');
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final min = timestamp.minute.toString().padLeft(2, '0');
    final ss = timestamp.second.toString().padLeft(2, '0');
    return 'leafia_backup_$yyyy$mm${dd}_$hh$min$ss.zip';
  }
}

class _ExportPhotoEntry {
  const _ExportPhotoEntry({
    required this.file,
    required this.archivePath,
  });

  final File file;
  final String archivePath;
}

class _DecodedBackup {
  const _DecodedBackup({
    required this.inspection,
    required this.databaseBytes,
    required this.photoEntries,
  });

  final BackupInspection inspection;
  final Uint8List databaseBytes;
  final List<ArchiveFile> photoEntries;
}
