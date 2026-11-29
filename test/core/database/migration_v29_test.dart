import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:breakdex/core/database/database.dart';

void main() {
  late Directory tempDir;
  late String dbPath;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('breakdex-v29-');
    dbPath = p.join(tempDir.path, 'app.db');
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  test(
    'v28 -> v29 adds the profile table without touching existing user rows',
    () async {
      // Create a current database, then step it back to v28 by removing only
      // the new table. This reproduces the upgrade input with real Drift
      // schema generation instead of a hand-maintained SQL fixture.
      final legacy = AppDatabase.forTesting(NativeDatabase(File(dbPath)));
      await legacy.into(legacy.moves).insert(
            MovesCompanion.insert(id: 'move-1', name: 'Roundhouse'),
          );
      await legacy.syncProvidersDao.insertProvider(
        SyncProvidersCompanion.insert(
          id: 'gdrive-1',
          providerType: 'gdrive',
          displayName: 'My Drive',
          createdAt: DateTime.utc(2026, 11, 29),
        ),
      );
      await legacy.customStatement('DROP TABLE user_profiles');
      await legacy.customStatement('PRAGMA user_version = 28');
      await legacy.close();

      final upgraded = AppDatabase.forTesting(NativeDatabase(File(dbPath)));
      addTearDown(() => upgraded.close());

      final moves = await upgraded.select(upgraded.moves).get();
      expect(moves, hasLength(1));
      expect(moves.single.name, 'Roundhouse');

      final providers = await upgraded.syncProvidersDao.getAll();
      expect(providers, hasLength(1));
      expect(providers.single.providerType, 'gdrive');

      final tables = await upgraded
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type='table' AND name='user_profiles'",
          )
          .get();
      expect(tables, hasLength(1));
      expect(await upgraded.select(upgraded.userProfiles).get(), isEmpty);
    },
  );

  test('profile upsert is keyed by userId and never replaces another user',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(() => db.close());

    final now = DateTime.utc(2026, 11, 29, 12);
    await db.userProfilesDao.upsert(
      UserProfilesCompanion.insert(
        id: 'p-1',
        userId: 'user-a',
        updatedAt: now,
        clientOpId: 'op-1',
        payload: '{"displayName":"A"}',
      ),
    );
    await db.userProfilesDao.upsert(
      UserProfilesCompanion.insert(
        id: 'p-2',
        userId: 'user-b',
        updatedAt: now,
        clientOpId: 'op-2',
        payload: '{"displayName":"B"}',
      ),
    );

    final all = await db.select(db.userProfiles).get();
    expect(all, hasLength(2));
    expect(
      (await db.userProfilesDao.getForUser('user-a'))?.payload,
      '{"displayName":"A"}',
    );
    expect(
      (await db.userProfilesDao.getForUser('user-b'))?.payload,
      '{"displayName":"B"}',
    );
  });
}
