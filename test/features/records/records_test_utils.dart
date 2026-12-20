import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mouid/core/db/database.dart';
import 'package:mouid/core/db/providers.dart';
import 'package:mouid/features/records/data/attachment_picker.dart';
import 'package:mouid/features/records/data/attachment_store.dart';
import 'package:mouid/features/records/records_routes.dart';

class FakeAttachmentStore implements AttachmentStore {
  final deleted = <String>[];
  final imported = <String>[];

  @override
  Future<void> delete(String relativePath) async => deleted.add(relativePath);

  @override
  Future<String> importFile(String sourcePath, String originalName) async {
    final rel = 'fake_${imported.length}_$originalName';
    imported.add(rel);
    return rel;
  }

  @override
  Future<File> resolve(String relativePath) async =>
      File('/nonexistent/$relativePath');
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
  Harness({this.locale = const Locale('en')})
      : db = AppDatabase.forTesting(NativeDatabase.memory()),
        store = FakeAttachmentStore(),
        picker = FakePicker();

  final AppDatabase db;
  final FakeAttachmentStore store;
  final FakePicker picker;
  final Locale locale;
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
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: locale,
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
        ),
      );
}
