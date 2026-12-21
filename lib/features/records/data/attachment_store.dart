import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

import '../../../core/db/vault.dart';

/// Keeps attachment files inside the app documents folder under `attachments/`.
/// The database stores only the path relative to that folder.
abstract class AttachmentStore {
  /// Copies [sourcePath] into the store and returns its relative path.
  Future<String> importFile(String sourcePath, String originalName);

  Future<void> delete(String relativePath);

  /// The plain bytes of a stored file (for `Image.memory`).
  Future<Uint8List> readBytes(String relativePath);

  /// Writes the plain bytes to a temporary file for apps that need a path
  /// (PDF viewer, share sheet). Pass the file to [releaseTemp] when done.
  Future<File> openTemp(String relativePath, String name);

  /// Deletes a file returned by [openTemp].
  Future<void> releaseTemp(File file);
}

/// File format of an encrypted attachment:
/// `MUIDENC1` (8 bytes) | nonce (12) | AES-256-GCM ciphertext | MAC (16).
class AttachmentCipher {
  AttachmentCipher._();

  static final magic = Uint8List.fromList('MUIDENC1'.codeUnits);
  static const _nonceLength = 12;
  static const _macLength = 16;

  static bool isEncrypted(List<int> bytes) {
    if (bytes.length < magic.length + _nonceLength + _macLength) return false;
    for (var i = 0; i < magic.length; i++) {
      if (bytes[i] != magic[i]) return false;
    }
    return true;
  }

  /// Encrypts [plain] with a fresh random nonce. Runs in another isolate.
  static Future<Uint8List> encrypt(List<int> plain, List<int> key) =>
      Isolate.run(() async {
        final rnd = Random.secure();
        final nonce = List<int>.generate(_nonceLength, (_) => rnd.nextInt(256));
        final box = await AesGcm.with256bits().encrypt(
          plain,
          secretKey: SecretKey(key),
          nonce: nonce,
        );
        return Uint8List.fromList([
          ...magic,
          ...box.nonce,
          ...box.cipherText,
          ...box.mac.bytes,
        ]);
      });

  /// Decrypts [data]; throws when it was changed or the key is wrong.
  static Future<Uint8List> decrypt(Uint8List data, List<int> key) =>
      Isolate.run(() async {
        if (!isEncrypted(data)) {
          throw const FormatException('not an encrypted attachment');
        }
        final nonceEnd = magic.length + _nonceLength;
        final box = SecretBox(
          data.sublist(nonceEnd, data.length - _macLength),
          nonce: data.sublist(magic.length, nonceEnd),
          mac: Mac(data.sublist(data.length - _macLength)),
        );
        final plain = await AesGcm.with256bits().decrypt(
          box,
          secretKey: SecretKey(key),
        );
        return Uint8List.fromList(plain);
      });
}

class LocalAttachmentStore implements AttachmentStore {
  LocalAttachmentStore({
    Future<Directory> Function()? rootProvider,
    Future<Directory> Function()? tempProvider,
    Future<List<int>> Function()? keyProvider,
  }) : _rootProvider = rootProvider ?? getApplicationDocumentsDirectory,
       _tempProvider = tempProvider ?? getTemporaryDirectory,
       _keyProvider =
           keyProvider ??
           (() async => (await Vault.keys()).fileKey.extractBytes());

  final Future<Directory> Function() _rootProvider;
  final Future<Directory> Function() _tempProvider;
  final Future<List<int>> Function() _keyProvider;
  static const _tmpSuffix = '.enc-tmp';
  int _counter = 0;
  Future<void>? _ready;

  /// Encrypts plain files left from before encryption and empties the temp
  /// folder of files left open by a crash. Runs once per store.
  Future<void> ensureReady() => _ready ??= _prepare();

  Future<void> _prepare() async {
    final temp = await _tempDir();
    await for (final f in temp.list()) {
      try {
        await f.delete(recursive: true);
      } catch (_) {}
    }
    await migratePlainFiles();
  }

  /// Encrypts every plain file in the store, in place: each file is written
  /// to a temp name and renamed over the original, so a crash leaves either
  /// the plain or the encrypted file, never a half one.
  Future<int> migratePlainFiles() async {
    final dir = await _dir();
    final key = await _keyProvider();
    var count = 0;
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      if (entity.path.endsWith(_tmpSuffix)) {
        await entity.delete();
        continue;
      }
      final bytes = await entity.readAsBytes();
      if (AttachmentCipher.isEncrypted(bytes)) continue;
      await _writeEncrypted(entity.path, bytes, key);
      count++;
    }
    return count;
  }

  Future<Directory> _dir() async {
    final root = await _rootProvider();
    final dir = Directory(p.join(root.path, 'attachments'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<Directory> _tempDir() async {
    final root = await _tempProvider();
    final dir = Directory(p.join(root.path, 'attachments-open'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<void> _writeEncrypted(
    String path,
    List<int> plain,
    List<int> key,
  ) async {
    final tmp = File('$path$_tmpSuffix');
    await tmp.writeAsBytes(
      await AttachmentCipher.encrypt(plain, key),
      flush: true,
    );
    await tmp.rename(path);
  }

  @override
  Future<String> importFile(String sourcePath, String originalName) async {
    await ensureReady();
    final dir = await _dir();
    final ext = p.extension(
      originalName.isNotEmpty ? originalName : sourcePath,
    );
    final name = '${DateTime.now().microsecondsSinceEpoch}_${_counter++}$ext';
    final plain = await File(sourcePath).readAsBytes();
    await _writeEncrypted(p.join(dir.path, name), plain, await _keyProvider());
    return name;
  }

  @override
  Future<void> delete(String relativePath) async {
    final file = File(p.join((await _dir()).path, relativePath));
    if (await file.exists()) await file.delete();
  }

  @override
  Future<Uint8List> readBytes(String relativePath) async {
    await ensureReady();
    final file = File(p.join((await _dir()).path, relativePath));
    return AttachmentCipher.decrypt(
      await file.readAsBytes(),
      await _keyProvider(),
    );
  }

  @override
  Future<File> openTemp(String relativePath, String name) async {
    final bytes = await readBytes(relativePath);
    final temp = await _tempDir();
    // A random folder keeps the original name without clashes.
    final folder = await temp.createTemp();
    final safe = p.basename(name).replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final file = File(p.join(folder.path, safe.isEmpty ? 'file' : safe));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  @override
  Future<void> releaseTemp(File file) async {
    final temp = await _tempDir();
    if (!p.isWithin(temp.path, file.path)) return;
    final parent = file.parent;
    if (await parent.exists()) await parent.delete(recursive: true);
  }
}

/// Opens a stored non-image attachment (a PDF) in the system viewer.
/// Overridable in tests.
final attachmentOpenerProvider =
    Provider<Future<void> Function(File file, String name)>(
      (ref) => (file, name) async {
        final bytes = await file.readAsBytes();
        await Printing.layoutPdf(onLayout: (_) async => bytes, name: name);
      },
    );

final attachmentStoreProvider = Provider<AttachmentStore>(
  (ref) => LocalAttachmentStore(),
);
