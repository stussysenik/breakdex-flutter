import 'package:breakdex/core/database/database.dart';
import 'package:breakdex/core/models/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_database.dart';

void main() {
  final at = DateTime.utc(2026, 11, 29, 12);

  test('payload round trip keeps only the two allowed fields', () {
    final profile = ProfileData(
      id: 'p-1',
      userId: 'user-a',
      updatedAt: at,
      clientOpId: 'op-1',
      displayName: 'Senik',
      avatarUrl: 'https://example.test/avatar.png',
    );

    final restored = ProfileData.fromPayload(
      id: profile.id,
      userId: profile.userId,
      updatedAt: profile.updatedAt,
      clientOpId: profile.clientOpId,
      payload: profile.payload,
    );

    expect(restored.displayName, 'Senik');
    expect(restored.avatarUrl, 'https://example.test/avatar.png');
    expect(restored.payload, profile.payload);
  });

  test('an empty profile stores both fields as null', () {
    final profile = ProfileData(
      id: 'p-2',
      userId: 'user-b',
      updatedAt: at,
      clientOpId: 'op-2',
    );

    expect(profile.payload, '{"displayName":null,"avatarUrl":null}');
    final restored = ProfileData.fromPayload(
      id: profile.id,
      userId: profile.userId,
      updatedAt: profile.updatedAt,
      clientOpId: profile.clientOpId,
      payload: profile.payload,
    );
    expect(restored.displayName, isNull);
    expect(restored.avatarUrl, isNull);
  });

  test('LWW uses the clock, not insertion order', () {
    final older = ProfileData(
      id: 'p-3',
      userId: 'user-c',
      updatedAt: at,
      clientOpId: 'op-old',
    );
    final newer = ProfileData(
      id: 'p-3',
      userId: 'user-c',
      updatedAt: at.add(const Duration(seconds: 1)),
      clientOpId: 'op-new',
    );

    expect(newer.winsOver(older), isTrue);
    expect(older.winsOver(newer), isFalse);
    expect(older.winsOver(older), isFalse);
  });

  test('a local row converts back into the domain model', () async {
    final db = createTestDatabase();
    addTearDown(() => db.close());
    await db.userProfilesDao.upsert(
      UserProfilesCompanion.insert(
        id: 'p-4',
        userId: 'user-d',
        updatedAt: at,
        clientOpId: 'op-4',
        payload: '{"displayName":"Dee","avatarUrl":null}',
      ),
    );

    final row = (await db.userProfilesDao.getForUser('user-d'))!;
    final profile = ProfileData.fromPayload(
      id: row.id,
      userId: row.userId,
      updatedAt: row.updatedAt,
      clientOpId: row.clientOpId,
      payload: row.payload,
    );

    expect(profile.displayName, 'Dee');
    expect(profile.avatarUrl, isNull);
  });
}
