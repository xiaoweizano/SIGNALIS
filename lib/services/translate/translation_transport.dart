import 'dart:convert';
import 'dart:io';

import '../../core/sensitive.dart';

/// Transport abstraction so translation providers are testable without
/// network access. Implemented over dart:io (no native plugins).
abstract interface class TranslationTransport {
  Future<String> getJson(Uri uri, {Map<String, String> headers});

  Future<String> postJson(
    Uri uri,
    Map<String, dynamic> body, {
    Map<String, String> headers,
  });
}

class HttpTranslationTransport implements TranslationTransport {
  HttpTranslationTransport({
    Duration timeout = const Duration(seconds: 25),
    HttpClient? client,
  })  : _timeout = timeout,
        _client = client ??
            (HttpClient()..connectionTimeout = const Duration(seconds: 15));

  final Duration _timeout;
  final HttpClient _client;

  @override
  Future<String> getJson(Uri uri,
      {Map<String, String> headers = const {}}) async {
    final HttpClientRequest request =
        await _client.getUrl(uri).timeout(_timeout);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    headers.forEach(request.headers.set);
    final HttpClientResponse response = await request.close().timeout(_timeout);
    final String body =
        await response.transform(utf8.decoder).join().timeout(_timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw TranslationException('HTTP ${response.statusCode}: ${_clip(body)}');
    }
    return body;
  }

  @override
  Future<String> postJson(
    Uri uri,
    Map<String, dynamic> body, {
    Map<String, String> headers = const {},
  }) async {
    final HttpClientRequest request =
        await _client.postUrl(uri).timeout(_timeout);
    request.headers.contentType = ContentType.json;
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    headers.forEach(request.headers.set);
    request.write(jsonEncode(body));
    final HttpClientResponse response = await request.close().timeout(_timeout);
    final String responseBody =
        await response.transform(utf8.decoder).join().timeout(_timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw TranslationException(
        'HTTP ${response.statusCode}: ${_clip(responseBody)}',
      );
    }
    return responseBody;
  }

  void close() => _client.close(force: true);

  String _clip(String value) {
    final String safe = Sensitive.safe(value);
    return safe.length > 200 ? '${safe.substring(0, 200)}…' : safe;
  }
}

class TranslationException implements Exception {
  const TranslationException(this.message);

  final String message;

  @override
  String toString() => 'TranslationException: $message';
}
