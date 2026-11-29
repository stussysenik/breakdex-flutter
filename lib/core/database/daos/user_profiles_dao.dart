import 'package:drift/drift.dart';

import 'package:breakdex/core/database/database.dart';
import 'package:breakdex/core/database/tables/user_profiles.dart';

part 'user_profiles_dao.g.dart';

/// Local mirror of the private Appwrite profile row, keyed by `userId`.
@DriftAccessor(tables: [UserProfiles])
class UserProfilesDao extends DatabaseAccessor<AppDatabase>
    with _$UserProfilesDaoMixin {
  UserProfilesDao(super.db);

  Stream<UserProfile?> watchForUser(final String userId) =>
      (select(userProfiles)..where((final t) => t.userId.equals(userId)))
          .watchSingleOrNull();

  Future<UserProfile?> getForUser(final String userId) =>
      (select(userProfiles)..where((final t) => t.userId.equals(userId)))
          .getSingleOrNull();

  /// Insert or replace by `userId`. Additive-only: a missing profile creates a
  /// row; an existing one is updated in place with LWW deferred to the caller.
  Future<bool> upsert(final UserProfilesCompanion entry) =>
      into(userProfiles)
          .insert(entry, mode: InsertMode.insertOrReplace)
          .then((final rowId) => rowId > 0);
}
