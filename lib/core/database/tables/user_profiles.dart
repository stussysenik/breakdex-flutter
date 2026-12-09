import 'package:drift/drift.dart';

/// Private per-user profile, one row per Appwrite `userId`.
///
/// Mirrors the Appwrite `profiles` row envelope (`id`, `userId`, `updatedAt`,
/// `clientOpId`, `payload`). `payload` is JSON and holds only `displayName` and
/// `avatarUrl`, both nullable. Additive-only: no existing table is touched.
class UserProfiles extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get clientOpId => text()();
  TextColumn get payload => text()();

  @override
  Set<Column> get primaryKey => {userId};
}
