import 'dart:io';

/// Resolves a writable data directory without third-party path_provider.
/// Desktop is fully supported; Android will move to a platform-provided app
/// directory in a later phase (the temporary fallback is not durable).
class AppPaths {
  AppPaths._();

  static Directory get dataDirectory {
    final String? override = Platform.environment['SIGNALIS_DATA_DIR'];
    if (override != null && override.isNotEmpty) {
      return Directory(override);
    }
    if (Platform.isWindows) {
      final String? appData = Platform.environment['APPDATA'];
      if (appData != null && appData.isNotEmpty) {
        return Directory('$appData\\SIGNALIS');
      }
    }
    if (Platform.isMacOS) {
      final String? home = Platform.environment['HOME'];
      if (home != null && home.isNotEmpty) {
        return Directory('$home/Library/Application Support/SIGNALIS');
      }
    }
    if (Platform.isLinux) {
      final String? xdg = Platform.environment['XDG_DATA_HOME'];
      if (xdg != null && xdg.isNotEmpty) {
        return Directory('$xdg/signalis');
      }
      final String? home = Platform.environment['HOME'];
      if (home != null && home.isNotEmpty) {
        return Directory('$home/.local/share/signalis');
      }
    }
    // Android: replace with a platform-channel app files directory later.
    return Directory('${Directory.systemTemp.path}/signalis');
  }

  static bool get isDurable => !Platform.isAndroid;
}
