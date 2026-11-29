import 'dart:convert';

import 'package:crypto/crypto.dart';

/// AWS Signature V4 signer for S3-compatible endpoints (S3, R2, MinIO, B2).
///
/// Pure Dart: no I/O, no platform imports, injectable clock. Every signed
/// request carries `x-amz-date`, `x-amz-content-sha256` and `authorization`.
class S3SigV4 {
  const S3SigV4({
    required this.accessKey,
    required this.secretKey,
    required this.region,
    this.service = 's3',
  });

  final String accessKey;
  final String secretKey;
  final String region;
  final String service;

  /// Signed [headers] for [method]/[url] over [payload], plus the host and
  /// the two required x-amz headers. [now] is injectable for exact tests.
  Map<String, String> sign({
    required final String method,
    required final Uri url,
    final Map<String, String> headers = const {},
    final List<int> payload = const [],
    DateTime? now,
  }) {
    final stamp = (now ?? DateTime.now().toUtc()).toUtc();
    final amzDate = _stamp(stamp);
    final date = amzDate.substring(0, 8);

    final payloadHash = _hex(sha256.convert(payload).bytes);
    final host = url.port == 80 || url.port == 443
        ? url.host
        : '${url.host}:${url.port}';
    final all = <String, String>{
      ...headers,
      'host': host,
      'x-amz-content-sha256': payloadHash,
      'x-amz-date': amzDate,
    };
    final names = all.keys.map((final k) => k.toLowerCase()).toList()..sort();
    final canonicalHeaders = names
        .map((final n) =>
            '$n:${all.entries.firstWhere((final e) => e.key.toLowerCase() == n).value.trim().replaceAll(RegExp(r'\s+'), ' ')}\n')
        .join();
    final signedHeaders = names.join(';');

    final query = url.queryParameters.entries
        .map((final e) =>
            '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .toList()
      ..sort();
    final canonicalUri = url.path.isEmpty ? '/' : url.path;
    final canonicalRequest = <String>[
      method.toUpperCase(),
      canonicalUri,
      query.join('&'),
      canonicalHeaders,
      signedHeaders,
      payloadHash,
    ].join('\n');

    final scope = '$date/$region/$service/aws4_request';
    final toSign = <String>[
      'AWS4-HMAC-SHA256',
      amzDate,
      scope,
      _hex(sha256.convert(utf8.encode(canonicalRequest)).bytes),
    ].join('\n');

    List<int> key = utf8.encode('AWS4$secretKey');
    for (final part in <String>[date, region, service, 'aws4_request']) {
      key = Hmac(sha256, key).convert(utf8.encode(part)).bytes;
    }
    final signature = _hex(Hmac(sha256, key).convert(utf8.encode(toSign)).bytes);

    return <String, String>{
      ...all,
      'authorization': 'AWS4-HMAC-SHA256 Credential=$accessKey/$scope, '
          'SignedHeaders=$signedHeaders, Signature=$signature',
    };
  }

  static String _hex(final List<int> bytes) => bytes
      .map((final b) => b.toRadixString(16).padLeft(2, '0'))
      .join();

  static String _stamp(final DateTime t) {
    String two(final int n) => n.toString().padLeft(2, '0');
    return '${t.year}${two(t.month)}${two(t.day)}T'
        '${two(t.hour)}${two(t.minute)}${two(t.second)}Z';
  }
}
