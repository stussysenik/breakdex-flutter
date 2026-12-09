import 'dart:convert';

import 'package:breakdex/core/sync/providers/s3_sigv4.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const signer = S3SigV4(
    accessKey: 'access',
    secretKey: 'secret',
    region: 'us-east-1',
  );
  final url = Uri.parse('https://s3.example.test/breakdex/abc.mp4');
  final now = DateTime.utc(2026, 11, 29, 12, 0, 0);

  Map<String, String> signFor(final List<int> payload) => signer.sign(
        method: 'PUT',
        url: url,
        payload: payload,
        now: now,
      );

  test('pins the exact AWS4-HMAC-SHA256 signature for a fixed request', () {
    final headers = signFor(utf8.encode('hello'));

    expect(headers['x-amz-date'], '20261129T120000Z');
    expect(
      headers['x-amz-content-sha256'],
      '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824',
    );
    expect(
      headers['authorization'],
      'AWS4-HMAC-SHA256 Credential=access/20261129/us-east-1/s3/aws4_request, '
      'SignedHeaders=host;x-amz-content-sha256;x-amz-date, '
      'Signature=88f33779327d749df12e519712f3a794ef041942bb4582f11c7d45068727ec5e',
    );
  });

  test('a different payload changes the signature', () {
    final a = signFor(utf8.encode('hello'))['authorization'];
    final b = signFor(utf8.encode('goodbye'))['authorization'];

    expect(a, isNot(b));
  });

  test('query parameter order does not change the signature', () {
    final a = signer.sign(
      method: 'GET',
      url: Uri.parse('https://r2.example.test/bucket/o?a=1&b=2'),
      now: now,
    );
    final b = signer.sign(
      method: 'GET',
      url: Uri.parse('https://r2.example.test/bucket/o?b=2&a=1'),
      now: now,
    );

    expect(a['authorization'], b['authorization']);
  });
}
