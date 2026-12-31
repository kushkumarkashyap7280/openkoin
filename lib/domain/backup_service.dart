import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;

enum BackupCompatibility { compatible, newerVersion, invalid }

class BackupManifest {
  const BackupManifest({
    required this.app,
    required this.schemaVersion,
    this.createdAt,
    this.currency,
  });

  final String app;
  final int schemaVersion;
  final String? createdAt;
  final String? currency;

  factory BackupManifest.fromJson(Map<String, dynamic> json) {
    return BackupManifest(
      app: (json['app'] ?? '').toString(),
      schemaVersion: (json['schemaVersion'] is int)
          ? json['schemaVersion'] as int
          : int.tryParse('${json['schemaVersion']}') ?? 0,
      createdAt: json['createdAt']?.toString(),
      currency: json['currency']?.toString(),
    );
  }
}

class BackupInspectionResult {
  const BackupInspectionResult({
    required this.status,
    this.manifest,
    this.xlsxBytes,
    this.vaultFiles = const {},
    this.errorMessage,
  });

  final BackupCompatibility status;
  final BackupManifest? manifest;
  final List<int>? xlsxBytes;

  /// Safe basename -> raw bytes for files inside `vault/`.
  final Map<String, List<int>> vaultFiles;
  final String? errorMessage;

  bool get isCompatible => status == BackupCompatibility.compatible;
}

/// Decodes and validates an OpenKoin `.zip` backup archive without touching
/// disk or database. Enforces schema compatibility and sanitizes vault paths
/// against directory traversal (`../`).
BackupInspectionResult inspectBackupZip(
  List<int> zipBytes, {
  required int currentSchemaVersion,
}) {
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(zipBytes);
  } catch (e) {
    return BackupInspectionResult(
      status: BackupCompatibility.invalid,
      errorMessage: 'Not a valid .zip backup file: $e',
    );
  }

  BackupManifest? manifest;
  List<int>? xlsxBytes;
  final vaultFiles = <String, List<int>>{};

  for (final file in archive) {
    if (!file.isFile) continue;
    final rawName = file.name.replaceAll('\\', '/');
    final content = file.content as List<int>;

    if (rawName == 'manifest.json') {
      try {
        final decoded = jsonDecode(utf8.decode(content));
        if (decoded is Map<String, dynamic>) {
          manifest = BackupManifest.fromJson(decoded);
        }
      } catch (_) {
        return const BackupInspectionResult(
          status: BackupCompatibility.invalid,
          errorMessage: 'Backup manifest.json is corrupted.',
        );
      }
    } else if (rawName == 'openkoin_data.xlsx') {
      xlsxBytes = content;
    } else if (rawName.startsWith('vault/')) {
      final safeName = p.basename(rawName);
      if (safeName.isNotEmpty && safeName != '.' && safeName != '..') {
        vaultFiles[safeName] = content;
      }
    }
  }

  if (manifest != null) {
    if (manifest.app.isNotEmpty && manifest.app != 'OpenKoin') {
      return BackupInspectionResult(
        status: BackupCompatibility.invalid,
        manifest: manifest,
        errorMessage: 'This backup was not created by OpenKoin.',
      );
    }
    if (manifest.schemaVersion > currentSchemaVersion) {
      return BackupInspectionResult(
        status: BackupCompatibility.newerVersion,
        manifest: manifest,
        errorMessage:
            'This backup is from a newer version (schema v${manifest.schemaVersion}). Please update OpenKoin before restoring.',
      );
    }
  }

  if (xlsxBytes == null || xlsxBytes.isEmpty) {
    return BackupInspectionResult(
      status: BackupCompatibility.invalid,
      manifest: manifest,
      errorMessage: 'Backup is missing openkoin_data.xlsx.',
    );
  }

  return BackupInspectionResult(
    status: BackupCompatibility.compatible,
    manifest: manifest,
    xlsxBytes: xlsxBytes,
    vaultFiles: vaultFiles,
  );
}
