import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/providers.dart';
import 'package:mouid/features/records/data/attachment_picker.dart';
import 'package:mouid/features/records/data/attachment_store.dart';
import 'package:mouid/features/records/records_routes.dart';

class FakeAttachmentStore implements AttachmentStore {
  final deleted = <String>[];
  final imported = <String>[];

  /// Throws on the import with this zero-based index, when set.
  int? failImportAt;

  /// Called before each delete is recorded.
  Future<void> Function(String relativePath)? onDelete;

  @override
  Future<void> delete(String relativePath) async {
    await onDelete?.call(relativePath);
    deleted.add(relativePath);
  }

  @override
  Future<String> importFile(String sourcePath, String originalName) async {
    if (failImportAt == imported.length) {
      throw const FileSystemException('disk full');
    }
    final rel = 'fake_${imported.length}_$originalName';
    imported.add(rel);
    return rel;
  }

  /// Real files to hand out from [readBytes] and [openTemp], by relative
  /// path. Missing paths fail like a missing stored file.
  final files = <String, File>{};

  /// Files given back through [releaseTemp].
  final released = <String>[];

  File _file(String relativePath) =>
      files[relativePath] ?? File('/nonexistent/$relativePath');

  @override
  Future<Uint8List> readBytes(String relativePath) =>
      _file(relativePath).readAsBytes();

  @override
  Future<File> openTemp(String relativePath, String name) async {
    final file = _file(relativePath);
    if (!await file.exists()) {
      throw FileSystemException('missing', file.path);
    }
    return file;
  }

  @override
  Future<void> releaseTemp(File file) async => released.add(file.path);
}

class FakePicker implements AttachmentPicker {
  FakePicker([this.files = const []]);
  List<PickedAttachment> files;

  @override
  Future<List<PickedAttachment>> pickFiles() async => files;

  @override
  Future<PickedAttachment?> takePhoto() async => null;
}

class Harness {
  Harness({this.locale = const Locale('en'), this.overrides = const []})
      : db = AppDatabase.forTesting(NativeDatabase.memory()),
        store = FakeAttachmentStore(),
        picker = FakePicker();

  final AppDatabase db;
  final FakeAttachmentStore store;
  final FakePicker picker;
  final Locale locale;
  final List<Override> overrides;

  /// Files passed to the system opener (PDF attachments).
  final opened = <(String path, String name)>[];
  late final GoRouter router = GoRouter(
    initialLocation: '/records',
    routes: [
      GoRoute(
        path: '/records',
        builder: (_, _) => const RecordsPage(),
        routes: recordsSubRoutes(),
      ),
      GoRoute(
        path: '/reminders/medicine/new',
        builder: (_, state) => Scaffold(
            body: Text('reminder:${state.uri.queryParameters['recordId']}')),
      ),
    ],
  );

  Widget app() => ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          attachmentStoreProvider.overrideWithValue(store),
          attachmentPickerProvider.overrideWithValue(picker),
          attachmentOpenerProvider.overrideWithValue(
              (file, name) async => opened.add((file.path, name))),
          ...overrides,
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
        ),
      );
}
