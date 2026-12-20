import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

/// Keeps attachment files inside the app documents folder under `attachments/`.
/// The database stores only the path relative to that folder.
abstract class AttachmentStore {
  /// Copies [sourcePath] into the store and returns its relative path.
  Future<String> importFile(String sourcePath, String originalName);

  Future<void> delete(String relativePath);

  Future<File> resolve(String relativePath);
}

class LocalAttachmentStore implements AttachmentStore {
  LocalAttachmentStore({Future<Directory> Function()? rootProvider})
      : _rootProvider = rootProvider ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _rootProvider;
  int _counter = 0;

  Future<Directory> _dir() async {
    final root = await _rootProvider();
    final dir = Directory(p.join(root.path, 'attachments'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  @override
  Future<String> importFile(String sourcePath, String originalName) async {
    final dir = await _dir();
    final ext = p.extension(originalName.isNotEmpty ? originalName : sourcePath);
    final name =
        '${DateTime.now().microsecondsSinceEpoch}_${_counter++}$ext';
    await File(sourcePath).copy(p.join(dir.path, name));
    return name;
  }

  @override
  Future<void> delete(String relativePath) async {
    final file = await resolve(relativePath);
    if (await file.exists()) await file.delete();
  }

  @override
  Future<File> resolve(String relativePath) async {
    final dir = await _dir();
    return File(p.join(dir.path, relativePath));
  }
}

/// Opens a stored non-image attachment (a PDF) in the system viewer.
/// Overridable in tests.
final attachmentOpenerProvider =
    Provider<Future<void> Function(File file, String name)>(
        (ref) => (file, name) async {
              final bytes = await file.readAsBytes();
              await Printing.layoutPdf(onLayout: (_) async => bytes, name: name);
            });

final attachmentStoreProvider =
    Provider<AttachmentStore>((ref) => LocalAttachmentStore());
