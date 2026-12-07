// ignore_for_file: deprecated_member_use
import 'package:flutter/services.dart';

/// Events emitted by the native tray menu. Mirrors `tray_controller.cpp`.
enum TrayEvent { show, briefing, sync, dataDir, quit }

/// Dart side of the `signalis/tray` channel.
///
/// The channel does not exist on platforms without a native implementation, so
/// every call degrades to a no-op and [isAvailable] stays false.
class TrayService {
  TrayService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('signalis/tray');

  final MethodChannel _channel;
  void Function(TrayEvent event)? onEvent;
  bool _available = false;
  bool _handlerAttached = false;

  bool get isAvailable => _available;

  /// Attaches the native callback handler. Safe to call before the binding
  /// exists (for example in pure-Dart tests): the handler is retried on first
  /// use instead of throwing.
  void attach() {
    if (_handlerAttached) {
      return;
    }
    try {
      _channel.setMethodCallHandler(_handleCall);
      _handlerAttached = true;
    } catch (_) {
      // No binding yet; calls remain no-ops.
    }
  }

  Future<void> _handleCall(MethodCall call) async {
    if (call.method == 'ready') {
      _available = true;
      return;
    }
    if (call.method == 'trayEvent' && call.arguments is String) {
      final String raw = call.arguments as String;
      final TrayEvent? event = _parse(raw);
      if (event != null) {
        onEvent?.call(event);
      }
    }
  }

  TrayEvent? _parse(String value) {
    for (final TrayEvent event in TrayEvent.values) {
      if (event.name == value) {
        return event;
      }
    }
    return null;
  }

  Future<void> setTooltip(String text) async {
    attach();
    try {
      await _channel.invokeMethod<void>('setTooltip', <String, dynamic>{
        'text': text,
      });
    } on MissingPluginException {
      _available = false;
    } on PlatformException {
      // Tooltip is cosmetic; ignore failures.
    }
  }

  Future<void> show() => _invoke('show');

  Future<void> hide() => _invoke('hide');

  Future<void> popup() => _invoke('popup');

  Future<void> quit() => _invoke('quit');

  Future<void> _invoke(String method) async {
    attach();
    try {
      await _channel.invokeMethod<void>(method);
    } on MissingPluginException {
      _available = false;
    } on PlatformException {
      // Ignore: the tray is optional.
    }
  }
}
