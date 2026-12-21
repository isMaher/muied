import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mouid/features/records/data/attachment_store.dart';

void main() {
  late Directory root;
  late Directory temp;
  late Directory src;
  final key = List<int>.generate(32, (i) => i);

  LocalAttachmentStore store([List<int>? k]) => LocalAttachmentStore(
    rootProvider: () async => root,
    tempProvider: () async => temp,
    keyProvider: () async => k ?? key,
  );

  File source(String name, List<int> bytes) =>
      File('${src.path}/$name')..writeAsBytesSync(bytes);

  setUp(() {
    final base = Directory.systemTemp.createTempSync('mouid_att');
    root = Directory('${base.path}/docs')..createSync();
    temp = Directory('${base.path}/tmp')..createSync();
    src = Directory('${base.path}/src')..createSync();
  });
  tearDown(() => root.parent.deleteSync(recursive: true));

  final secret = utf8.encode('%PDF-1.4 diagnosis: asthma');

  test('imported file is encrypted on disk and reads back', () async {
    final s = store();
    final rel = await s.importFile(source('r.pdf', secret).path, 'r.pdf');
    expect(rel, endsWith('.pdf'));

    final onDisk = File('${root.path}/attachments/$rel').readAsBytesSync();
    expect(AttachmentCipher.isEncrypted(onDisk), isTrue);
    expect(
      utf8.decode(onDisk, allowMalformed: true).contains('asthma'),
      isFalse,
    );
    expect(await s.readBytes(rel), secret);
  });

  test('two imports of the same file use different nonces', () async {
    final s = store();
    final a = await s.importFile(source('a.png', secret).path, 'a.png');
    final b = await s.importFile(source('a.png', secret).path, 'a.png');
    expect(
      File('${root.path}/attachments/$a').readAsBytesSync(),
      isNot(File('${root.path}/attachments/$b').readAsBytesSync()),
    );
  });

  test('openTemp writes a plain copy; releaseTemp removes it', () async {
    final s = store();
    final rel = await s.importFile(source('r.pdf', secret).path, 'r.pdf');
    final file = await s.openTemp(rel, 'Lab report.pdf');
    expect(file.path, startsWith(temp.path));
    expect(file.path, endsWith('Lab report.pdf'));
    expect(file.readAsBytesSync(), secret);

    await s.releaseTemp(file);
    expect(file.existsSync(), isFalse);
    expect(file.parent.existsSync(), isFalse);
  });

  test('leftover temp files are cleared on first use', () async {
    final stale = Directory('${temp.path}/attachments-open/x')
      ..createSync(recursive: true);
    File('${stale.path}/old.pdf').writeAsBytesSync(secret);
    await store().ensureReady();
    expect(stale.existsSync(), isFalse);
  });

  test('existing plain files are encrypted once, in place', () async {
    final dir = Directory('${root.path}/attachments')..createSync();
    File('${dir.path}/1_0.png').writeAsBytesSync(secret);
    File('${dir.path}/2_0.pdf.enc-tmp').writeAsBytesSync([1, 2]);

    final s = store();
    await s.ensureReady();

    final names = dir.listSync().map((e) => e.uri.pathSegments.last).toList();
    expect(names, ['1_0.png']);
    expect(
      AttachmentCipher.isEncrypted(
        File('${dir.path}/1_0.png').readAsBytesSync(),
      ),
      isTrue,
    );
    expect(await s.readBytes('1_0.png'), secret);
    expect(await store().migratePlainFiles(), 0);
  });

  test('wrong key or a changed file fails to decrypt', () async {
    final s = store();
    final rel = await s.importFile(source('r.pdf', secret).path, 'r.pdf');
    final other = store(List<int>.filled(32, 7));
    await expectLater(other.readBytes(rel), throwsA(anything));

    final f = File('${root.path}/attachments/$rel');
    final bytes = Uint8List.fromList(f.readAsBytesSync());
    bytes[bytes.length - 20] ^= 1;
    f.writeAsBytesSync(bytes);
    await expectLater(s.readBytes(rel), throwsA(anything));
  });

  test('delete removes the stored file', () async {
    final s = store();
    final rel = await s.importFile(source('r.pdf', secret).path, 'r.pdf');
    await s.delete(rel);
    expect(File('${root.path}/attachments/$rel').existsSync(), isFalse);
    await s.delete('missing.pdf');
  });
}
