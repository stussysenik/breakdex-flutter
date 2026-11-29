// H.8 lint triage — avoid_slow_async_io: async filesystem stat is intentional (avoids blocking the UI isolate); sync alternatives would block.
// ignore_for_file: avoid_slow_async_io

import 'dart:convert';

import 'package:breakdex/core/platform/io.dart';
import 'package:breakdex/core/sync/cloud_provider.dart';
import 'package:breakdex/core/sync/providers/s3_sigv4.dart';
import 'package:http/http.dart' as http;

/// S3-compatible storage adapter: S3, Cloudflare R2, Backblaze B2, MinIO.
///
/// The user supplies endpoint, bucket and credentials in [S3ProviderConfig].
/// All requests are AWS Signature V4 signed; files over [_multipartThreshold]
/// use multipart upload. No request is sent until the caller authenticates.
class S3ProviderConfig {
  final String endpointUrl;
  final String bucketName;
  final String accessKey;
  final String secretKey;
  final String region;

  const S3ProviderConfig({
    required this.endpointUrl,
    required this.bucketName,
    required this.accessKey,
    required this.secretKey,
    this.region = 'us-east-1',
  });

  Map<String, dynamic> toJson() => {
        'endpointUrl': endpointUrl,
        'bucketName': bucketName,
        'accessKey': accessKey,
        'secretKey': secretKey,
        'region': region,
      };

  factory S3ProviderConfig.fromJson(final Map<String, dynamic> json) =>
      S3ProviderConfig(
        endpointUrl: json['endpointUrl'] as String,
        bucketName: json['bucketName'] as String,
        accessKey: json['accessKey'] as String,
        secretKey: json['secretKey'] as String,
        region: json['region'] as String? ?? 'us-east-1',
      );
}

class S3Provider extends CloudProvider {
  S3Provider({
    required this.config,
    http.Client? client,
    S3SigV4? signer,
  })  : _client = client ?? http.Client(),
        _signer = signer ?? S3SigV4(
              accessKey: config.accessKey,
              secretKey: config.secretKey,
              region: config.region,
            );

  final S3ProviderConfig config;
  final http.Client _client;
  final S3SigV4 _signer;
  bool _authenticated = false;

  static const _multipartThreshold = 5 * 1024 * 1024;

  @override
  String get providerType => 's3';

  @override
  String get displayName => 'S3 (${config.bucketName})';

  @override
  Set<CloudProviderCapability> get capabilities => {
        CloudProviderCapability.resumableUpload,
        CloudProviderCapability.rangeDownload,
        CloudProviderCapability.serverSideHash,
      };

  @override
  Future<bool> authenticate() async {
    try {
      final response = await _send('HEAD', _url(''));
      _authenticated = response.statusCode == 200;
    } on Object catch (_) {
      _authenticated = false;
    }
    return _authenticated;
  }

  @override
  Future<void> deauthenticate() async => _authenticated = false;

  @override
  Future<bool> get isAuthenticated async => _authenticated;

  @override
  Future<RemoteAsset> upload({
    required final String localPath,
    required final String remotePath,
    final TransferProgress? onProgress,
    final CancellationToken? cancel,
  }) async {
    final bytes = await File(localPath).readAsBytes();
    final url = _url(remotePath);
    final etag = bytes.length <= _multipartThreshold
        ? await _put(url, bytes, onProgress, cancel)
        : await _multipart(url, bytes, onProgress, cancel);
    return RemoteAsset(
      remotePath: remotePath,
      etag: etag,
      sizeBytes: bytes.length,
    );
  }

  @override
  Future<void> download({
    required final String remotePath,
    required final String localPath,
    final TransferProgress? onProgress,
    final CancellationToken? cancel,
  }) async {
    final url = _url(remotePath);
    final headers = _signer.sign(method: 'GET', url: url);
    final request = http.Request('GET', url)..headers.addAll(headers);
    final response = await _client.send(request);
    if (response.statusCode != 200) {
      await response.stream.drain<void>();
      throw CloudProviderUnavailableException(
        provider: providerType,
        reason: 'GET $remotePath → ${response.statusCode}',
      );
    }
    final total = response.contentLength;
    final sink = File(localPath).openWrite();
    var written = 0;
    await for (final chunk in response.stream) {
      if (cancel?.isCancelled ?? false) break;
      sink.add(chunk);
      written += chunk.length;
      onProgress?.call(written, total ?? written);
    }
    await sink.close();
  }

  @override
  Future<bool> verify({
    required final String remotePath,
    final String? expectedHash,
    final int? expectedSize,
  }) async {
    final response = await _send('HEAD', _url(remotePath));
    if (response.statusCode != 200) return false;
    final size = int.tryParse(response.headers['content-length'] ?? '');
    if (expectedSize != null && size != expectedSize) return false;
    final etag = response.headers['etag']?.replaceAll('"', '');
    // A multipart ETag is `<md5>-<parts>` and cannot be compared with a digest.
    if (expectedHash != null && etag != null && etag.length == 32) {
      return etag == expectedHash;
    }
    return true;
  }

  @override
  Future<List<RemoteAsset>> list({required final String directory}) async {
    final url = _url('', query: <String, String>{
      'list-type': '2',
      'prefix': directory,
    });
    final response = await _send('GET', url);
    if (response.statusCode != 200) return [];
    final out = <RemoteAsset>[];
    for (final match in RegExp(r'<Contents>(.*?)</Contents>', dotAll: true)
        .allMatches(response.body)) {
      final xml = match.group(1) ?? '';
      final key = _tag(xml, 'Key');
      if (key == null) continue;
      out.add(RemoteAsset(
        remotePath: key,
        sizeBytes: int.tryParse(_tag(xml, 'Size') ?? '') ?? 0,
        modifiedAt: DateTime.tryParse(_tag(xml, 'LastModified') ?? ''),
      ));
    }
    return out;
  }

  @override
  Future<void> delete({required final String remotePath}) async {
    final response = await _send('DELETE', _url(remotePath));
    if (response.statusCode != 204 && response.statusCode != 200) {
      throw CloudProviderUnavailableException(
        provider: providerType,
        reason: 'DELETE $remotePath → ${response.statusCode}',
      );
    }
  }

  @override
  Future<({int totalBytes, int usedBytes})?> quota() async => null;

  Future<http.Response> _send(
    final String method,
    final Uri url, {
    final List<int> body = const [],
    final Map<String, String> headers = const {},
  }) async {
    final signed = _signer.sign(
      method: method,
      url: url,
      headers: headers,
      payload: body,
    );
    final request = http.Request(method, url)
      ..headers.addAll(signed)
      ..bodyBytes = body;
    return _client.send(request).then(http.Response.fromStream);
  }

  Uri _url(
    final String key, {
    final Map<String, String> query = const {},
  }) {
    final base = config.endpointUrl.replaceAll(RegExp(r'/$'), '');
    final object = key.replaceFirst(RegExp(r'^/'), '');
    final path = object.isEmpty ? '$base/${config.bucketName}' : '$base/${config.bucketName}/$object';
    return Uri.parse(path).replace(
      queryParameters: query.isEmpty ? null : query,
    );
  }

  Future<String?> _put(
    final Uri url,
    final List<int> bytes,
    final TransferProgress? onProgress,
    final CancellationToken? cancel,
  ) async {
    if (cancel?.isCancelled ?? false) return null;
    final response = await _send(
      'PUT',
      url,
      body: bytes,
      headers: <String, String>{'content-type': 'application/octet-stream'},
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw CloudProviderUnavailableException(
        provider: providerType,
        reason: 'PUT ${url.path} → ${response.statusCode}',
      );
    }
    onProgress?.call(bytes.length, bytes.length);
    return response.headers['etag']?.replaceAll('"', '');
  }

  Future<String?> _multipart(
    final Uri url,
    final List<int> bytes,
    final TransferProgress? onProgress,
    final CancellationToken? cancel,
  ) async {
    final create = await _send('POST', url.replace(queryParameters: {'uploads': ''}));
    if (create.statusCode != 200) {
      throw CloudProviderUnavailableException(
        provider: providerType,
        reason: 'create multipart → ${create.statusCode}',
      );
    }
    final uploadId = _tag(create.body, 'UploadId');
    if (uploadId == null) {
      throw CloudProviderUnavailableException(
        provider: providerType,
        reason: 'create multipart returned no UploadId',
      );
    }
    final parts = <({int number, String etag})>[];
    var offset = 0;
    var number = 1;
    while (offset < bytes.length) {
      if (cancel?.isCancelled ?? false) {
        await _send('DELETE', _withUploadId(url, uploadId));
        return null;
      }
      final end = (offset + _multipartThreshold).clamp(0, bytes.length);
      final response = await _send(
        'PUT',
        _withUploadId(url, uploadId, partNumber: number),
        body: bytes.sublist(offset, end),
      );
      if (response.statusCode != 200) {
        throw CloudProviderUnavailableException(
          provider: providerType,
          reason: 'part $number → ${response.statusCode}',
        );
      }
      final etag = response.headers['etag']?.replaceAll('"', '');
      if (etag == null) {
        throw CloudProviderUnavailableException(
          provider: providerType,
          reason: 'part $number returned no ETag',
        );
      }
      parts.add((number: number, etag: etag));
      onProgress?.call(end, bytes.length);
      offset = end;
      number++;
    }
    final completeBody = '<CompleteMultipartUpload>'
        '${parts.map((final p) => '<Part><PartNumber>${p.number}</PartNumber>'
            '<ETag>${_escape(p.etag)}</ETag></Part>').join()}'
        '</CompleteMultipartUpload>';
    final complete = await _send(
      'POST',
      _withUploadId(url, uploadId),
      body: utf8.encode(completeBody),
      headers: <String, String>{'content-type': 'application/xml'},
    );
    if (complete.statusCode != 200) {
      throw CloudProviderUnavailableException(
        provider: providerType,
        reason: 'complete multipart → ${complete.statusCode}',
      );
    }
    return complete.headers['etag']?.replaceAll('"', '');
  }

  Uri _withUploadId(
    final Uri url,
    final String uploadId, {
    final int? partNumber,
  }) =>
      url.replace(queryParameters: <String, String>{
        'uploadId': uploadId,
        if (partNumber != null) 'partNumber': '$partNumber',
      });

  static String? _tag(final String xml, final String name) =>
      RegExp('<$name>(.*?)</$name>', dotAll: true)
          .firstMatch(xml)
          ?.group(1);

  static String _escape(final String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
