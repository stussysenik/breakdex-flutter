import 'dart:convert';

import 'package:breakdex/core/database/database.dart';
import 'package:breakdex/core/providers.dart';
import 'package:breakdex/core/sync/cloud_provider.dart';
import 'package:breakdex/core/sync/providers/s3_provider.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = createTestDatabase();
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> enrollS3({
    required final String id,
    required final String configJson,
    required final bool enabled,
  }) =>
      db.syncProvidersDao.insertProvider(
        SyncProvidersCompanion.insert(
          id: id,
          providerType: 's3',
          displayName: 'Work S3',
          createdAt: DateTime.utc(2026, 11, 29),
          enabled: Value(enabled),
          configJson: Value(configJson),
        ),
      );

  String s3ConfigJson() => jsonEncode(
        const S3ProviderConfig(
          endpointUrl: 'https://s3.example.test',
          bucketName: 'breakdex',
          accessKey: 'access',
          secretKey: 'secret',
          region: 'eu-central-1',
        ).toJson(),
      );

  test('an enabled s3 row resolves to a configured S3Provider', () async {
    await enrollS3(id: 's3-1', configJson: s3ConfigJson(), enabled: true);

    final providers = await container.read(cloudProvidersProvider.future);

    expect(providers, hasLength(1));
    final provider = providers.single;
    expect(provider, isA<S3Provider>());
    expect(provider.providerType, 's3');
    expect((provider as S3Provider).config.bucketName, 'breakdex');
    expect(provider.config.endpointUrl, 'https://s3.example.test');
    expect(provider.config.region, 'eu-central-1');
  });

  test('a disabled s3 row does not instantiate a provider', () async {
    await enrollS3(id: 's3-off', configJson: s3ConfigJson(), enabled: false);

    final providers = await container.read(cloudProvidersProvider.future);

    expect(providers, isEmpty);
  });

  test('a malformed s3 config is skipped instead of crashing the registry',
      () async {
    await enrollS3(id: 's3-bad', configJson: '{not-json', enabled: true);

    final providers = await container.read(cloudProvidersProvider.future);

    expect(providers, isEmpty);
  });

  test('S3ProviderConfig survives a JSON round trip', () {
    const original = S3ProviderConfig(
      endpointUrl: 'https://r2.example.test',
      bucketName: 'media',
      accessKey: 'key',
      secretKey: 'shh',
    );

    final restored = S3ProviderConfig.fromJson(original.toJson());

    expect(restored.endpointUrl, original.endpointUrl);
    expect(restored.bucketName, original.bucketName);
    expect(restored.accessKey, original.accessKey);
    expect(restored.secretKey, original.secretKey);
    expect(restored.region, 'us-east-1');
  });

  test('the registered s3 provider is advertised as a CloudProvider', () async {
    await enrollS3(id: 's3-contract', configJson: s3ConfigJson(), enabled: true);

    final providers = await container.read(cloudProvidersProvider.future);
    final provider = providers.single;

    expect(provider, isA<CloudProvider>());
    expect(
      provider.capabilities,
      containsAll(<CloudProviderCapability>{
        CloudProviderCapability.resumableUpload,
        CloudProviderCapability.rangeDownload,
        CloudProviderCapability.serverSideHash,
      }),
    );
  });
}
