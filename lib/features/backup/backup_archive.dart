import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cryptography/dart.dart';
import 'package:path/path.dart' as p;

import 'backup_crypto.dart';

const manifestName = 'manifest.json';
const dbEntryName = 'db.sqlite';
const attachmentsPrefix = 'attachments/';

/// Current layout of the zip inside a backup.
const archiveFormat = 1;

String sha256Hex(List<int> bytes) => const DartSha256()
    .hashSync(bytes)
    .bytes
    .map((b) => b.toRadixString(16).padLeft(2, '0'))
    .join();

/// Contents of a backup after decryption.
class BackupContents {
  const BackupContents({
    required this.schemaVersion,
    required this.createdAt,
    required this.db,
    required this.attachments,
    this.counts = const {},
  });

  final int schemaVersion;
  final DateTime createdAt;
  final Uint8List db;

  /// File name (no folders) to bytes.
  final Map<String, Uint8List> attachments;

  /// Row count per table, for display and sanity checks.
  final Map<String, int> counts;
}

/// Zips [c] with a manifest that lists a SHA-256 for every file.
Uint8List packBackup(BackupContents c) {
  final files = <String, Uint8List>{
    dbEntryName: c.db,
    for (final e in c.attachments.entries)
      '$attachmentsPrefix${e.key}': e.value,
  };
  final manifest = {
    'format': archiveFormat,
    'app': 'muied',
    'schemaVersion': c.schemaVersion,
    'createdAt': c.createdAt.toUtc().toIso8601String(),
    'counts': c.counts,
    'files': {for (final e in files.entries) e.key: sha256Hex(e.value)},
  };
  final archive = Archive()
    ..add(ArchiveFile.bytes(manifestName, utf8.encode(jsonEncode(manifest))));
  for (final e in files.entries) {
    archive.add(ArchiveFile.bytes(e.key, e.value));
  }
  return ZipEncoder().encodeBytes(archive);
}

bool _safeAttachmentName(String name) =>
    name.isNotEmpty &&
    name == p.basename(name) &&
    name != '.' &&
    name != '..' &&
    !name.contains('\\');

/// Unzips and checks a backup. Throws [BackupException] with
/// [BackupError.corrupted] on any mismatch.
BackupContents unpackBackup(Uint8List zip) {
  Never bad(String why) => throw BackupException(BackupError.corrupted, why);
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(zip, verify: true);
  } catch (_) {
    bad('zip');
  }
  final entries = <String, Uint8List>{};
  for (final f in archive.files) {
    if (!f.isFile) continue;
    final bytes = f.readBytes();
    if (bytes == null) bad('entry ${f.name}');
    entries[f.name] = bytes;
  }
  final rawManifest = entries.remove(manifestName) ?? bad('no manifest');
  final Map<String, dynamic> m;
  try {
    m = jsonDecode(utf8.decode(rawManifest)) as Map<String, dynamic>;
  } catch (_) {
    bad('manifest');
  }
  if (m['app'] != 'muied') bad('app');
  if (m['format'] != archiveFormat) {
    throw const BackupException(BackupError.unsupportedVersion);
  }
  final schema = m['schemaVersion'];
  final created = DateTime.tryParse('${m['createdAt']}');
  final hashes = m['files'];
  if (schema is! int || created == null || hashes is! Map) bad('fields');

  if (hashes.length != entries.length) bad('file count');
  final attachments = <String, Uint8List>{};
  Uint8List? db;
  for (final e in entries.entries) {
    if (hashes[e.key] != sha256Hex(e.value)) bad('hash ${e.key}');
    if (e.key == dbEntryName) {
      db = e.value;
    } else if (e.key.startsWith(attachmentsPrefix)) {
      final name = e.key.substring(attachmentsPrefix.length);
      if (!_safeAttachmentName(name)) bad('name ${e.key}');
      attachments[name] = e.value;
    } else {
      bad('unexpected ${e.key}');
    }
  }
  if (db == null) bad('no database');
  final counts = <String, int>{
    for (final e in ((m['counts'] as Map?) ?? const {}).entries)
      if (e.value is int) '${e.key}': e.value as int,
  };
  return BackupContents(
    schemaVersion: schema,
    createdAt: created,
    db: db,
    attachments: attachments,
    counts: counts,
  );
}
