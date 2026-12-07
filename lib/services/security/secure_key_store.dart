import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';

/// Secure API-key storage boundary.
///
/// Windows uses the OS DPAPI (CryptProtectData/CryptUnprotectData) through
/// dart:ffi — no native plugin, so the CMake build path is unaffected. Android
/// and the other desktop platforms fall back to a clearly-marked in-memory
/// store until platform adapters exist; callers can check [isSupported] and
/// surface that to the user.
abstract interface class SecureKeyStore {
  Future<void> write(String provider, String value);

  Future<String?> read(String provider);

  Future<void> delete(String provider);

  Future<bool> get isSupported;

  /// Human-readable description for settings UI.
  String get description;
}

class InMemorySecureKeyStore implements SecureKeyStore {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<void> write(String provider, String value) async {
    _values[provider] = value;
  }

  @override
  Future<String?> read(String provider) async => _values[provider];

  @override
  Future<void> delete(String provider) async {
    _values.remove(provider);
  }

  @override
  Future<bool> get isSupported async => true;

  @override
  String get description => '内存（重启后失效）';
}

class UnsupportedSecureKeyStore implements SecureKeyStore {
  @override
  Future<void> write(String provider, String value) async {
    throw UnsupportedError(
      'Secure storage is not configured for this platform',
    );
  }

  @override
  Future<String?> read(String provider) async => null;

  @override
  Future<void> delete(String provider) async {}

  @override
  Future<bool> get isSupported async => false;

  @override
  String get description => '当前平台未配置安全存储';
}

/// File-backed store that encrypts each value with Windows DPAPI. The user
/// scope means only the same Windows account can decrypt the payload.
class WindowsDpapiKeyStore implements SecureKeyStore {
  WindowsDpapiKeyStore({File? file})
      : _file =
            file ?? File('${_defaultDirectory()}\\SIGNALIS\\secure-keys.json');

  final File _file;

  static String _defaultDirectory() {
    final String? appData = Platform.environment['APPDATA'];
    return appData ?? Directory.systemTemp.path;
  }

  @override
  Future<bool> get isSupported async => Dpapi.isAvailable;

  @override
  String get description =>
      Dpapi.isAvailable ? 'Windows DPAPI（仅当前账户可解密）' : 'DPAPI 不可用';

  @override
  Future<void> write(String provider, String value) async {
    final Map<String, dynamic> data = await _load();
    final String? protected = Dpapi.protect(value);
    if (protected == null) {
      throw UnsupportedError('DPAPI encryption failed');
    }
    data[provider] = protected;
    await _save(data);
  }

  @override
  Future<String?> read(String provider) async {
    final Map<String, dynamic> data = await _load();
    final Object? value = data[provider];
    if (value is! String) {
      return null;
    }
    return Dpapi.unprotect(value);
  }

  @override
  Future<void> delete(String provider) async {
    final Map<String, dynamic> data = await _load();
    if (data.remove(provider) != null) {
      await _save(data);
    }
  }

  Future<Map<String, dynamic>> _load() async {
    if (!await _file.exists()) {
      return <String, dynamic>{};
    }
    try {
      final Object? decoded = jsonDecode(await _file.readAsString());
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      // Corrupt key file: treat as empty rather than crashing startup.
    }
    return <String, dynamic>{};
  }

  Future<void> _save(Map<String, dynamic> data) async {
    await _file.parent.create(recursive: true);
    final File temp = File(
      '${_file.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    await temp.writeAsString(jsonEncode(data), flush: true);
    if (await _file.exists()) {
      await _file.delete();
    }
    await temp.rename(_file.path);
  }
}

/// Minimal DPAPI binding (crypt32.dll). Returns base64 of the protected blob.
class Dpapi {
  Dpapi._();

  static final bool _isWindows = Platform.isWindows;
  static ffi.DynamicLibrary? _crypt32;

  static bool get isAvailable => _isWindows && _bind() != null;

  static ffi.DynamicLibrary? _bind() {
    if (!_isWindows) {
      return null;
    }
    try {
      return _crypt32 ??= ffi.DynamicLibrary.open('crypt32.dll');
    } catch (_) {
      return null;
    }
  }

  static String? protect(String plaintext) {
    if (!isAvailable) {
      return null;
    }
    return _withBlob(
      plaintext,
      (ffi.Pointer<_DataBlob> input, ffi.Pointer<_DataBlob> output) {
        final int ok = _CryptProtectData(
          input,
          ffi.nullptr,
          ffi.nullptr,
          ffi.nullptr,
          ffi.nullptr,
          0,
          output,
        );
        return ok;
      },
    );
  }

  static String? unprotect(String base64Blob) {
    if (!isAvailable) {
      return null;
    }
    final List<int> bytes = base64Decode(base64Blob);
    final String? base64Plain = _withBlobBytes(
      bytes,
      (ffi.Pointer<_DataBlob> input, ffi.Pointer<_DataBlob> output) {
        return _CryptUnprotectData(
          input,
          ffi.nullptr,
          ffi.nullptr,
          ffi.nullptr,
          ffi.nullptr,
          0,
          output,
        );
      },
    );
    if (base64Plain == null) {
      return null;
    }
    // _withBlobBytes returns base64 of raw bytes; decode back to plaintext.
    return utf8.decode(base64Decode(base64Plain));
  }

  static String? _withBlob(
    String plaintext,
    int Function(ffi.Pointer<_DataBlob>, ffi.Pointer<_DataBlob>) operation,
  ) {
    return _withBlobBytes(utf8.encode(plaintext), operation);
  }

  static String? _withBlobBytes(
    List<int> bytes,
    int Function(ffi.Pointer<_DataBlob>, ffi.Pointer<_DataBlob>) operation,
  ) {
    if (!isAvailable) {
      return null;
    }
    // Zero a small buffer first so the struct fields that DPAPI does not
    // touch are never garbage.
    final ffi.Pointer<ffi.Uint8> data = malloc<ffi.Uint8>(bytes.length);
    final ffi.Pointer<_DataBlob> input = malloc<_DataBlob>();
    final ffi.Pointer<_DataBlob> output = malloc<_DataBlob>();
    try {
      for (int i = 0; i < bytes.length; i++) {
        data[i] = bytes[i];
      }
      _zeroBlob(input);
      _zeroBlob(output);
      input.ref
        ..cbData = bytes.length
        ..pbData = data;
      final int ok = operation(input, output);
      if (ok == 0 || output.ref.pbData == ffi.nullptr) {
        return null;
      }
      final List<int> result = List<int>.generate(
        output.ref.cbData,
        (int i) => output.ref.pbData[i],
      );
      return base64Encode(result);
    } finally {
      if (output.ref.pbData != ffi.nullptr) {
        _LocalFree(output.ref.pbData.cast());
      }
      malloc.free(data);
      malloc.free(input);
      malloc.free(output);
    }
  }

  static void _zeroBlob(ffi.Pointer<_DataBlob> blob) {
    blob.ref
      ..cbData = 0
      ..pbData = ffi.nullptr;
  }

  static late final int Function(
    ffi.Pointer<_DataBlob>,
    ffi.Pointer<ffi.Uint16>,
    ffi.Pointer<_DataBlob>,
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<_CryptIntegerBlob>,
    int,
    ffi.Pointer<_DataBlob>,
  ) _CryptProtectData = _bind()!.lookupFunction<
      ffi.Int Function(
        ffi.Pointer<_DataBlob>,
        ffi.Pointer<ffi.Uint16>,
        ffi.Pointer<_DataBlob>,
        ffi.Pointer<ffi.Void>,
        ffi.Pointer<_CryptIntegerBlob>,
        ffi.Uint32,
        ffi.Pointer<_DataBlob>,
      ),
      int Function(
        ffi.Pointer<_DataBlob>,
        ffi.Pointer<ffi.Uint16>,
        ffi.Pointer<_DataBlob>,
        ffi.Pointer<ffi.Void>,
        ffi.Pointer<_CryptIntegerBlob>,
        int,
        ffi.Pointer<_DataBlob>,
      )>('CryptProtectData');

  static late final int Function(
    ffi.Pointer<_DataBlob>,
    ffi.Pointer<ffi.Uint16>,
    ffi.Pointer<_DataBlob>,
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<_CryptIntegerBlob>,
    int,
    ffi.Pointer<_DataBlob>,
  ) _CryptUnprotectData = _bind()!.lookupFunction<
      ffi.Int Function(
        ffi.Pointer<_DataBlob>,
        ffi.Pointer<ffi.Uint16>,
        ffi.Pointer<_DataBlob>,
        ffi.Pointer<ffi.Void>,
        ffi.Pointer<_CryptIntegerBlob>,
        ffi.Uint32,
        ffi.Pointer<_DataBlob>,
      ),
      int Function(
        ffi.Pointer<_DataBlob>,
        ffi.Pointer<ffi.Uint16>,
        ffi.Pointer<_DataBlob>,
        ffi.Pointer<ffi.Void>,
        ffi.Pointer<_CryptIntegerBlob>,
        int,
        ffi.Pointer<_DataBlob>,
      )>('CryptUnprotectData');

  // LocalAlloc/LocalFree live in kernel32, not crypt32.
  static ffi.DynamicLibrary? _kernel32;
  static ffi.DynamicLibrary? _bindKernel32() {
    if (!_isWindows) {
      return null;
    }
    try {
      return _kernel32 ??= ffi.DynamicLibrary.open('kernel32.dll');
    } catch (_) {
      return null;
    }
  }

  static late final ffi.Pointer<ffi.Void> Function(ffi.Pointer<ffi.Void>)
      _LocalFree = _bindKernel32()!.lookupFunction<
          ffi.Pointer<ffi.Void> Function(ffi.Pointer<ffi.Void>),
          ffi.Pointer<ffi.Void> Function(ffi.Pointer<ffi.Void>)>('LocalFree');
}

final class _DataBlob extends ffi.Struct {
  @ffi.Uint32()
  external int cbData;

  external ffi.Pointer<ffi.Uint8> pbData;
}

final class _CryptIntegerBlob extends ffi.Struct {
  @ffi.Uint32()
  external int cbData;

  external ffi.Pointer<ffi.Uint8> pbData;
}

/// Picks the best available store for the current platform.
SecureKeyStore createSecureKeyStore() {
  if (!kIsWeb && Platform.isWindows && Dpapi.isAvailable) {
    return WindowsDpapiKeyStore();
  }
  return InMemorySecureKeyStore();
}
