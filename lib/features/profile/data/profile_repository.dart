import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database.dart';
import '../../../core/db/providers.dart';

class ProfileRepository {
  ProfileRepository(this._db);

  final AppDatabase _db;

  Stream<Profile?> watch() => (_db.select(_db.profiles)
        ..where((p) => p.id.equals(1)))
      .watchSingleOrNull();

  /// Upserts the single profile row (id = 1); absent fields keep their value.
  Future<void> save(ProfilesCompanion profile) async {
    await _db
        .into(_db.profiles)
        .insertOnConflictUpdate(profile.copyWith(id: const Value(1)));
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(appDatabaseProvider)),
);
