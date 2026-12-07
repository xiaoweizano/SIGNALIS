import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/services/security/secure_key_store.dart';

void main() {
  group('InMemorySecureKeyStore', () {
    test('writes, reads and deletes', () async {
      final InMemorySecureKeyStore store = InMemorySecureKeyStore();
      expect(await store.isSupported, isTrue);
      expect(await store.read('openai'), isNull);
      await store.write('openai', 'sk-demo');
      expect(await store.read('openai'), 'sk-demo');
      await store.delete('openai');
      expect(await store.read('openai'), isNull);
    });
  });

  group('UnsupportedSecureKeyStore', () {
    test('degrades without exposing secrets', () async {
      final UnsupportedSecureKeyStore store = UnsupportedSecureKeyStore();
      expect(await store.isSupported, isFalse);
      expect(await store.read('openai'), isNull);
      expect(() => store.write('openai', 'secret'), throwsUnsupportedError);
    });
  });

  group('WindowsDpapiKeyStore', () {
    late Directory directory;

    setUp(() {
      directory = Directory.systemTemp.createTempSync('signalis_dpapi_test_');
    });

    tearDown(() {
      if (directory.existsSync()) {
        directory.deleteSync(recursive: true);
      }
    });

    test(
      'round-trips through DPAPI and stores no plaintext',
      () async {
        final File file = File('${directory.path}/secure-keys.json');
        final WindowsDpapiKeyStore store = WindowsDpapiKeyStore(file: file);
        const String secret = 'sk-super-secret-value-123';

        await store.write('openai', secret);
        expect(await store.read('openai'), secret);

        final String raw = file.readAsStringSync();
        expect(raw, isNot(contains(secret)));
        expect(raw, contains('openai'));

        await store.delete('openai');
        expect(await store.read('openai'), isNull);
      },
      skip: !Platform.isWindows || !Dpapi.isAvailable
          ? 'DPAPI only available on Windows'
          : false,
    );

    test(
      'values written by one instance are readable by another',
      () async {
        final String path = '${directory.path}/shared.json';
        await WindowsDpapiKeyStore(file: File(path)).write('github', 'ghp_x');
        expect(await WindowsDpapiKeyStore(file: File(path)).read('github'),
            'ghp_x');
      },
      skip: !Platform.isWindows || !Dpapi.isAvailable
          ? 'DPAPI only available on Windows'
          : false,
    );
  });

  test('factory selects DPAPI on Windows', () async {
    final SecureKeyStore store = createSecureKeyStore();
    if (Platform.isWindows && Dpapi.isAvailable) {
      expect(store, isA<WindowsDpapiKeyStore>());
      expect(store.description, contains('DPAPI'));
    } else {
      expect(store, isA<InMemorySecureKeyStore>());
    }
  });
}
