import 'dart:convert';
import 'dart:io';

import 'package:breakdex/core/sync/cloud_provider.dart';
import 'package:breakdex/core/sync/providers/s3_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class FakeS3Client extends http.BaseClient {
  final List<http.Request> requests = [];
  final Map<String, ({int status, String body, Map<String, String> headers})>
      responses = {};

  void respond(
    final String method,
    final String fragment, {
    required final int status,
    final String body = '',
    final Map<String, String> headers = const {},
  }) =>
      responses['$method:$fragment'] = (status: status, body: body, headers: headers);

  @override
  Future<http.StreamedResponse> send(final http.BaseRequest request) async {
    final req = request as http.Request;
    requests.add(req);
    final key = responses.keys.firstWhere(
      (final k) => k.startsWith('${req.method}:') && req.url.toString().contains(k.split(':').skip(1).join(':')),
      orElse: () => '',
    );
    final reply = responses[key] ?? (status: 404, body: '', headers: const {});
    final bytes = utf8.encode(reply.body);
    return http.StreamedResponse(
      Stream.value(bytes),
      reply.status,
      headers: reply.headers,
      contentLength: bytes.length,
    );
  }
}

void main() {
  late Directory dir;
  late FakeS3Client client;
  late S3Provider provider;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('breakdex-s3-');
    client = FakeS3Client();
    provider = S3Provider(
      config: const S3ProviderConfig(
        endpointUrl: 'https://r2.example.test',
        bucketName: 'media',
        accessKey: 'access',
        secretKey: 'secret',
        region: 'auto',
      ),
      client: client,
    );
  });

  tearDown(() => dir.deleteSync(recursive: true));

  String writeFile(final String name, final int bytes) {
    final path = '${dir.path}/$name';
    File(path).writeAsBytesSync(List<int>.filled(bytes, 7));
    return path;
  }

  test('authenticate is false until a signed HEAD bucket succeeds', () async {
    expect(await provider.isAuthenticated, isFalse);
    client.respond('HEAD', 'media', status: 503);
    expect(await provider.authenticate(), isFalse);
    expect(await provider.isAuthenticated, isFalse);

    client.responses.clear();
    client.respond('HEAD', 'media', status: 200);
    expect(await provider.authenticate(), isTrue);
    expect(await provider.isAuthenticated, isTrue);
    expect(client.requests.last.headers['authorization'],
        startsWith('AWS4-HMAC-SHA256 Credential=access/'));
    await provider.deauthenticate();
    expect(await provider.isAuthenticated, isFalse);
  });

  test('verify compares size only on 200 and reports 404 as absent', () async {
    client.respond('HEAD', 'missing.mp4', status: 404);
    expect(
      await provider.verify(remotePath: 'missing.mp4', expectedSize: 4),
      isFalse,
    );

    client.respond('HEAD', 'a.mp4',
        status: 200, headers: <String, String>{'content-length': '4'});
    expect(await provider.verify(remotePath: 'a.mp4', expectedSize: 4), isTrue);
    expect(await provider.verify(remotePath: 'a.mp4', expectedSize: 5), isFalse);
  });

  test('a small upload PUTs signed bytes and reports the ETag', () async {
    final path = writeFile('small.mp4', 4);
    client.respond('PUT', 'small.mp4',
        status: 200, headers: <String, String>{'etag': '"abc"'});
    final progress = <int>[];

    final asset = await provider.upload(
      localPath: path,
      remotePath: 'small.mp4',
      onProgress: (final done, final total) => progress.add(done),
    );

    expect(asset.remotePath, 'small.mp4');
    expect(asset.sizeBytes, 4);
    expect(asset.etag, 'abc');
    expect(progress, <int>[4]);
    expect(client.requests.single.headers['x-amz-content-sha256'],
        isNotEmpty);
  });

  test('a large upload uses multipart parts and completes them', () async {
    final path = writeFile('big.mp4', 5 * 1024 * 1024 + 1);
    client.respond('POST', 'uploads',
        status: 200,
        body: '<InitiateMultipartUploadResult><UploadId>u1</UploadId>'
            '</InitiateMultipartUploadResult>');
    client.respond('PUT', 'partNumber=1',
        status: 200, headers: <String, String>{'etag': '"p1"'});
    client.respond('PUT', 'partNumber=2',
        status: 200, headers: <String, String>{'etag': '"p2"'});
    client.respond('POST', 'uploadId=u1',
        status: 200, headers: <String, String>{'etag': '"done"'});
    final progress = <int>[];

    final asset = await provider.upload(
      localPath: path,
      remotePath: 'big.mp4',
      onProgress: (final done, final total) => progress.add(done),
    );

    expect(asset.etag, 'done');
    expect(progress.length, 2);
    expect(
      client.requests
          .where((final r) => r.method == 'PUT' && r.url.query.contains('partNumber'))
          .length,
      2,
    );
    final complete = client.requests.lastWhere(
      (final r) => r.method == 'POST' && !r.url.query.contains('uploads'),
    );
    expect(complete.url.query, 'uploadId=u1');
  });

  test('download writes bytes and list/delete speak S3 verbs', () async {
    client.respond('GET', 'clip.mp4', status: 200, body: 'bytes');
    client.respond('GET', 'list-type=2',
        status: 200,
        body: '<ListBucketResult><Contents><Key>clip.mp4</Key>'
            '<Size>5</Size><LastModified>2026-11-29T12:00:00.000Z</LastModified>'
            '</Contents></ListBucketResult>');
    client.respond('DELETE', 'clip.mp4', status: 204);
    final progress = <int>[];

    await provider.download(
      remotePath: 'clip.mp4',
      localPath: '${dir.path}/out.mp4',
      onProgress: (final done, final total) => progress.add(done),
    );
    expect(File('${dir.path}/out.mp4').readAsStringSync(), 'bytes');
    expect(progress, isNotEmpty);

    final listed = await provider.list(directory: 'media/');
    expect(listed.single.remotePath, 'clip.mp4');
    expect(listed.single.sizeBytes, 5);

    await provider.delete(remotePath: 'clip.mp4');
    expect(client.requests.last.method, 'DELETE');
  });

  test('a failed PUT throws instead of claiming an upload succeeded', () async {
    client.respond('PUT', 'bad.mp4', status: 403);
    await expectLater(
      provider.upload(localPath: writeFile('bad.mp4', 4), remotePath: 'bad.mp4'),
      throwsA(isA<CloudProviderUnavailableException>()),
    );
  });
}
