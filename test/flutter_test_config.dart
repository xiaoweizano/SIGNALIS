import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Flutter's test renderer uses the Ahem test font by default, which has no
/// CJK glyphs. Load a system CJK font under that family so golden screenshots
/// render Chinese text correctly on Windows. The app itself uses the platform
/// font stack at runtime.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final File font = File(r'C:\Windows\Fonts\simhei.ttf');
  if (font.existsSync()) {
    final Uint8List bytes = font.readAsBytesSync();
    final FontLoader loader = FontLoader('Segoe UI')
      ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
    await loader.load();
  }
  final File icons = File(
    r'F:\dev\flutter\bin\cache\dart-sdk\bin\resources\devtools\assets\fonts\MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    final Uint8List bytes = icons.readAsBytesSync();
    final FontLoader loader = FontLoader('MaterialIcons')
      ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
    await loader.load();
  }
  await testMain();
}
