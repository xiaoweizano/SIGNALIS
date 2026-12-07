// ignore_for_file: deprecated_member_use
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/data/repositories/signalis_repository.dart';
import 'package:signalis/services/tray/tray_service.dart';
import 'package:signalis/state/app_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel('signalis/tray');
  final List<MethodCall> nativeCalls = <MethodCall>[];
  final TestDefaultBinaryMessenger messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    nativeCalls.clear();
    messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      nativeCalls.add(call);
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  /// Simulates the native side pushing an event to Dart.
  Future<void> emitFromNative(Object event) => messenger.handlePlatformMessage(
        'signalis/tray',
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('trayEvent', event),
        ),
        (_) {},
      );

  test('events from native reach the handler', () async {
    final TrayService tray = TrayService()..attach();
    final List<TrayEvent> events = <TrayEvent>[];
    tray.onEvent = events.add;
    await emitFromNative('sync');
    await emitFromNative('briefing');
    await emitFromNative('unknown');
    expect(events, <TrayEvent>[TrayEvent.sync, TrayEvent.briefing]);
  });

  test('ready marks the tray available', () async {
    final TrayService tray = TrayService()..attach();
    expect(tray.isAvailable, isFalse);
    await messenger.handlePlatformMessage(
      'signalis/tray',
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('ready'),
      ),
      (_) {},
    );
    expect(tray.isAvailable, isTrue);
  });

  test('outgoing calls hit the native channel', () async {
    final TrayService tray = TrayService()..attach();
    await tray.setTooltip('SIGNALIS');
    await tray.show();
    await tray.hide();
    await tray.popup();
    await tray.quit();
    expect(
      nativeCalls.map((MethodCall call) => call.method),
      <String>['setTooltip', 'show', 'hide', 'popup', 'quit'],
    );
    expect(
      (nativeCalls.first.arguments as Map<dynamic, dynamic>)['text'],
      'SIGNALIS',
    );
  });

  group('AppStore tray handling', () {
    late AppStore store;

    setUp(() => store = AppStore(repository: InMemoryMutableRepository()));
    tearDown(() => store.dispose());

    test('briefing event switches section and clears hidden state', () {
      store.handleTrayEvent(TrayEvent.briefing);
      expect(store.section.name, 'briefing');
      expect(store.trayHiddenToTray, isFalse);
    });

    test('data directory event opens settings', () {
      store.handleTrayEvent(TrayEvent.dataDir);
      expect(store.section.name, 'settings');
    });

    test('show event restores from tray', () {
      store.handleTrayEvent(TrayEvent.show);
      expect(store.trayHiddenToTray, isFalse);
    });
  });
}
