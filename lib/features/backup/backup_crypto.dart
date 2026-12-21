import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

/// Why a backup could not be read or restored.
enum BackupError {
  /// Not a Muied backup (bad magic or truncated header).
  notABackup,

  /// Written by a newer format this build does not know.
  unsupportedVersion,

  /// The passphrase does not match.
  wrongPassphrase,

  /// The passphrase matches but the content is damaged or was changed.
  corrupted,

  /// The database inside is from a newer app version.
  newerSchema,

  /// Swapping in the restored data failed; the old data was put back.
  restoreFailed,
}

class BackupException implements Exception {
  const BackupException(this.error, [this.detail]);
  final BackupError error;
  final String? detail;

  @override
  String toString() =>
      'BackupException(${error.name}${detail == null ? '' : ': $detail'})';
}

/// Passphrase encryption for backup files.
///
/// Layout (big endian), all of it bound to the ciphertext as AES-GCM AAD:
///
/// | bytes | field                                              |
/// | ----- | -------------------------------------------------- |
/// | 8     | magic `MUIEDBAK`                                   |
/// | 1     | format version (1)                                 |
/// | 1     | KDF id (1 = PBKDF2-HMAC-SHA256)                     |
/// | 4     | KDF iterations                                     |
/// | 1     | salt length, then the salt (16 random bytes)       |
/// | 12    | AES-GCM nonce (random)                             |
/// | 32    | key check: SHA-256 of the second half of the key   |
///
/// then the ciphertext and the 16-byte GCM tag. PBKDF2 derives 64 bytes:
/// the first 32 are the AES-256 key, the last 32 only feed the key check,
/// so a wrong passphrase is told apart from a damaged file.
class BackupCrypto {
  const BackupCrypto({this.iterations = defaultIterations});

  static final magic = ascii.encode('MUIEDBAK');
  static const formatVersion = 1;
  static const kdfPbkdf2Sha256 = 1;
  static const minIterations = 210000;
  static const defaultIterations = 310000;

  /// Upper bound so a crafted file cannot hang the app.
  static const maxIterations = 5000000;
  static const saltLength = 16;
  static const nonceLength = 12;
  static const checkLength = 32;
  static const tagLength = 16;

  final int iterations;

  /// Encrypts [plain] in a background isolate.
  Future<Uint8List> encrypt(Uint8List plain, String passphrase) {
    final it = iterations;
    return Isolate.run(() => _encrypt(plain, passphrase, it));
  }

  /// Decrypts [data] in a background isolate. Throws [BackupException].
  Future<Uint8List> decrypt(Uint8List data, String passphrase) =>
      Isolate.run(() => _decrypt(data, passphrase));
}

Uint8List _random(int n) {
  final r = Random.secure();
  return Uint8List.fromList(List.generate(n, (_) => r.nextInt(256)));
}

Future<({List<int> key, List<int> check})> _derive(
  String passphrase,
  List<int> salt,
  int iterations,
) async {
  final kdf = DartPbkdf2(
    macAlgorithm: const DartHmac(DartSha256()),
    iterations: iterations,
    bits: 512,
    // Runs in its own isolate, so no need to yield to the event loop.
    pauseFrequency: 1 << 30,
  );
  final secret = await kdf.deriveKey(
    secretKey: SecretKey(utf8.encode(passphrase)),
    nonce: salt,
  );
  final bytes = await secret.extractBytes();
  final check = const DartSha256().hashSync(bytes.sublist(32)).bytes;
  return (key: bytes.sublist(0, 32), check: check);
}

Future<Uint8List> _encrypt(
  Uint8List plain,
  String passphrase,
  int iterations,
) async {
  if (iterations < BackupCrypto.minIterations) {
    throw ArgumentError.value(iterations, 'iterations', 'too low');
  }
  final salt = _random(BackupCrypto.saltLength);
  final nonce = _random(BackupCrypto.nonceLength);
  final d = await _derive(passphrase, salt, iterations);
  final header = BytesBuilder()
    ..add(BackupCrypto.magic)
    ..addByte(BackupCrypto.formatVersion)
    ..addByte(BackupCrypto.kdfPbkdf2Sha256)
    ..add((ByteData(4)..setUint32(0, iterations)).buffer.asUint8List())
    ..addByte(salt.length)
    ..add(salt)
    ..add(nonce)
    ..add(d.check);
  final headerBytes = header.toBytes();
  final box = await DartAesGcm.with256bits().encrypt(
    plain,
    secretKey: SecretKey(d.key),
    nonce: nonce,
    aad: headerBytes,
  );
  return (BytesBuilder(copy: false)
        ..add(headerBytes)
        ..add(box.cipherText)
        ..add(box.mac.bytes))
      .toBytes();
}

Future<Uint8List> _decrypt(Uint8List data, String passphrase) async {
  const fixed = 8 + 1 + 1 + 4 + 1;
  final magic = BackupCrypto.magic;
  if (data.length < fixed) throw const BackupException(BackupError.notABackup);
  for (var i = 0; i < magic.length; i++) {
    if (data[i] != magic[i]) {
      throw const BackupException(BackupError.notABackup);
    }
  }
  if (data[8] != BackupCrypto.formatVersion ||
      data[9] != BackupCrypto.kdfPbkdf2Sha256) {
    throw const BackupException(BackupError.unsupportedVersion);
  }
  final iterations = ByteData.sublistView(data, 10, 14).getUint32(0);
  final saltLen = data[14];
  final headerLen =
      fixed + saltLen + BackupCrypto.nonceLength + BackupCrypto.checkLength;
  if (iterations < BackupCrypto.minIterations ||
      iterations > BackupCrypto.maxIterations ||
      saltLen < 16 ||
      data.length < headerLen + BackupCrypto.tagLength) {
    throw const BackupException(BackupError.corrupted, 'header');
  }
  var o = fixed;
  final salt = data.sublist(o, o += saltLen);
  final nonce = data.sublist(o, o += BackupCrypto.nonceLength);
  final check = data.sublist(o, o += BackupCrypto.checkLength);
  final header = data.sublist(0, headerLen);

  final d = await _derive(passphrase, salt, iterations);
  var diff = 0;
  for (var i = 0; i < check.length; i++) {
    diff |= check[i] ^ d.check[i];
  }
  if (diff != 0) throw const BackupException(BackupError.wrongPassphrase);

  final body = data.sublist(headerLen);
  final box = SecretBox(
    body.sublist(0, body.length - BackupCrypto.tagLength),
    nonce: nonce,
    mac: Mac(body.sublist(body.length - BackupCrypto.tagLength)),
  );
  try {
    final clear = await DartAesGcm.with256bits().decrypt(
      box,
      secretKey: SecretKey(d.key),
      aad: header,
    );
    return Uint8List.fromList(clear);
  } on SecretBoxAuthenticationError {
    throw const BackupException(BackupError.corrupted, 'tag');
  }
}
