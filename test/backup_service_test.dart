import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openkoin/domain/backup_service.dart';

List<int> _makeZip({
  Map<String, dynamic>? manifest,
  List<int>? xlsx,
  Map<String, List<int>> vault = const {},
}) {
  final archive = Archive();
  if (manifest != null) {
    final m = utf8.encode(jsonEncode(manifest));
    archive.addFile(ArchiveFile('manifest.json', m.length, m));
  }
  if (xlsx != null) {
    archive.addFile(ArchiveFile('openkoin_data.xlsx', xlsx.length, xlsx));
  }
  for (final e in vault.entries) {
    archive.addFile(ArchiveFile(e.key, e.value.length, e.value));
  }
  return ZipEncoder().encode(archive)!;
}

void main() {
  test('accepts same-version and older-version OpenKoin backups', () {
    final bytes = _makeZip(
      manifest: {
        'app': 'OpenKoin',
        'schemaVersion': 1,
        'createdAt': '2026-12-31T10:00:00Z',
        'currency': 'INR',
      },
      xlsx: [1, 2, 3, 4],
      vault: {'vault/receipt_1.png': [9, 8, 7]},
    );

    final result = inspectBackupZip(bytes, currentSchemaVersion: 2);
    expect(result.status, BackupCompatibility.compatible);
    expect(result.isCompatible, isTrue);
    expect(result.manifest?.schemaVersion, 1);
    expect(result.manifest?.currency, 'INR');
    expect(result.xlsxBytes, [1, 2, 3, 4]);
    expect(result.vaultFiles['receipt_1.png'], [9, 8, 7]);
  });

  test('rejects backups from a newer schema version', () {
    final bytes = _makeZip(
      manifest: {'app': 'OpenKoin', 'schemaVersion': 5},
      xlsx: [1, 2, 3],
    );

    final result = inspectBackupZip(bytes, currentSchemaVersion: 2);
    expect(result.status, BackupCompatibility.newerVersion);
    expect(result.isCompatible, isFalse);
    expect(result.errorMessage, contains('schema v5'));
  });

  test('rejects corrupt zips, missing xlsx, and foreign app manifests', () {
    expect(
      inspectBackupZip([0, 1, 2, 3], currentSchemaVersion: 2).status,
      BackupCompatibility.invalid,
    );
    expect(
      inspectBackupZip(
        _makeZip(manifest: {'app': 'OpenKoin', 'schemaVersion': 2}),
        currentSchemaVersion: 2,
      ).status,
      BackupCompatibility.invalid,
    );
    expect(
      inspectBackupZip(
        _makeZip(
          manifest: {'app': 'OtherApp', 'schemaVersion': 1},
          xlsx: [1, 2, 3],
        ),
        currentSchemaVersion: 2,
      ).status,
      BackupCompatibility.invalid,
    );
  });

  test('sanitizes vault paths against directory traversal', () {
    final bytes = _makeZip(
      manifest: {'app': 'OpenKoin', 'schemaVersion': 2},
      xlsx: [1, 2, 3],
      vault: {'vault/../../evil.png': [4, 5, 6]},
    );

    final result = inspectBackupZip(bytes, currentSchemaVersion: 2);
    expect(result.isCompatible, isTrue);
    expect(result.vaultFiles.containsKey('evil.png'), isTrue);
    expect(result.vaultFiles.keys.any((k) => k.contains('..')), isFalse);
  });
}
