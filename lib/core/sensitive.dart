import 'package:signalis/core/app_paths.dart';

/// Central helpers so secrets never leak into logs, exports or error strings.
class Sensitive {
  Sensitive._();

  static final RegExp _keyLike = RegExp(
    r'(sk-[A-Za-z0-9_\-]{12,}|ghp_[A-Za-z0-9]{20,}|gho_[A-Za-z0-9]{20,}'
    r'|Bearer\s+[A-Za-z0-9._\-]{12,}|[A-Za-z0-9+/]{40,}={0,2})',
    caseSensitive: false,
  );

  static final RegExp _windowsHome = RegExp(
    r'[A-Za-z]:[\\/]Users[\\/][^\\/\s]+',
    caseSensitive: false,
  );

  static final RegExp _posixHome = RegExp(r'/(?:home|Users)/[^/\s]+');

  /// Masks anything that looks like an API key or HTTP auth header.
  static String redact(String text) => text.replaceAll(_keyLike, '[redacted]');

  /// Rewrites local paths (the app data dir and generic home profile paths)
  /// to a placeholder so exported/logged text does not leak absolute paths.
  static String scrubPaths(String text) {
    String result = text;
    final String dataDir = AppPaths.dataDirectory.path;
    if (dataDir.isNotEmpty) {
      result = result.replaceAll(dataDir, '<data>');
      final String forwardSlashed = dataDir.replaceAll(r'\', '/');
      if (forwardSlashed != dataDir) {
        result = result.replaceAll(forwardSlashed, '<data>');
      }
    }
    result = result.replaceAll(_windowsHome, '<home>');
    result = result.replaceAll(_posixHome, '<home>');
    return result;
  }

  /// Convenience for logs / error messages shown to the user.
  static String safe(String text) => scrubPaths(redact(text));
}
