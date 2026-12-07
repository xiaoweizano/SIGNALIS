import 'dart:convert';
import 'dart:io';

/// Result of a conditional GET.
class FetchResult {
  const FetchResult({
    required this.statusCode,
    required this.body,
    this.etag,
    this.lastModified,
    this.url,
  });

  final int statusCode;
  final String body;
  final String? etag;
  final String? lastModified;
  final String? url;

  bool get notModified => statusCode == 304;
}

/// Abstraction over GET so tests and future providers can substitute it.
abstract interface class HttpFetcher {
  Future<FetchResult> get(
    Uri uri, {
    String? etag,
    String? lastModified,
    Map<String, String> headers,
  });
}

/// Minimal HTTP client built on dart:io with proxy, timeout, retry and
/// conditional-GET support. No native plugins, so the Windows CMake build and
/// Android tooling are unaffected.
class FetchClient implements HttpFetcher {
  FetchClient({
    this.timeout = const Duration(seconds: 20),
    this.retries = 2,
    this.userAgent = 'SIGNALIS/1.0 (+RSS intelligence)',
    HttpClient? httpClient,
  }) : _client = httpClient ?? _buildClient();

  final Duration timeout;
  final int retries;
  final String userAgent;
  final HttpClient _client;

  static HttpClient _buildClient() {
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..autoUncompress = true;
    return client;
  }

  void close() => _client.close(force: true);

  @override
  Future<FetchResult> get(
    Uri uri, {
    String? etag,
    String? lastModified,
    Map<String, String> headers = const <String, String>{},
  }) async {
    Object? lastError;
    for (int attempt = 0; attempt <= retries; attempt++) {
      try {
        return await _getOnce(
          uri,
          etag: etag,
          lastModified: lastModified,
          headers: headers,
        );
      } on SocketException catch (error) {
        lastError = error;
      } on HttpException catch (error) {
        lastError = error;
      } on HandshakeException catch (error) {
        lastError = error;
      } on TimeoutException {
        lastError = 'timeout';
      }
      if (attempt < retries) {
        await Future<void>.delayed(Duration(milliseconds: 400 * (attempt + 1)));
      }
    }
    throw NetworkException('GET ${uri.host} failed: $lastError');
  }

  Future<FetchResult> _getOnce(
    Uri uri, {
    String? etag,
    String? lastModified,
    Map<String, String> headers = const <String, String>{},
  }) async {
    final HttpClientRequest request =
        await _client.getUrl(uri).timeout(timeout);
    request.headers.set(HttpHeaders.userAgentHeader, userAgent);
    request.headers.set(HttpHeaders.acceptHeader,
        'application/rss+xml, application/atom+xml, application/xml, text/xml, application/json, */*');
    headers.forEach(request.headers.set);
    if (etag != null) {
      request.headers.set(HttpHeaders.ifNoneMatchHeader, etag);
    }
    if (lastModified != null) {
      request.headers.set(HttpHeaders.ifModifiedSinceHeader, lastModified);
    }
    final HttpClientResponse response = await request.close().timeout(timeout);
    if (response.statusCode == HttpStatus.notModified) {
      await response.drain<void>();
      return FetchResult(statusCode: 304, body: '');
    }
    final String body =
        await response.transform(utf8.decoder).join().timeout(timeout);
    return FetchResult(
      statusCode: response.statusCode,
      body: body,
      etag: response.headers.value(HttpHeaders.etagHeader),
      lastModified: response.headers.value(HttpHeaders.lastModifiedHeader),
      url: response.redirects.isEmpty
          ? uri.toString()
          : response.redirects.last.location.toString(),
    );
  }
}

class NetworkException implements Exception {
  const NetworkException(this.message);

  final String message;

  @override
  String toString() => 'NetworkException: $message';
}

class TimeoutException implements Exception {
  const TimeoutException();

  @override
  String toString() => 'TimeoutException';
}
