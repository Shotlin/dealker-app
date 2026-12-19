import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dealker_app/core/security/encryption_helper.dart';
import 'package:dealker_app/core/storage/safe_secure_storage.dart';
import 'package:dealker_app/core/storage/secure_storage_service.dart';

/// Acts like a phone whose saved data came back from Android backup: every call fails
/// with BAD_DECRYPT until the store is wiped.
class _RestoredFromBackup extends Fake implements FlutterSecureStorage {
  bool wiped = false;
  int wipes = 0;
  final Map<String, String> data = <String, String>{'access_token': 'old-token'};

  PlatformException get _bad => PlatformException(
        code: 'Exception encountered',
        message: 'read, javax.crypto.BadPaddingException: BAD_DECRYPT',
      );

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (!wiped) throw _bad;
    return data[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (!wiped) throw _bad;
    if (value != null) data[key] = value;
  }

  @override
  Future<void> deleteAll({
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    wiped = true;
    wipes++;
    data.clear();
  }
}

void main() {
  test('an unreadable store is wiped once and reads as empty', () async {
    final _RestoredFromBackup store = _RestoredFromBackup();
    final SafeSecureStorage safe = SafeSecureStorage(store);
    expect(await safe.read('access_token'), isNull);
    expect(store.wipes, 1);
    await safe.write('access_token', 'new');
    expect(await safe.read('access_token'), 'new');
    expect(store.wipes, 1);
  });

  test('the signed-in check sees a signed-out user instead of crashing', () async {
    final SecureStorageService s = SecureStorageService(storage: _RestoredFromBackup());
    expect(await s.getAccessToken(), isNull);
    expect(await s.getRefreshToken(), isNull);
  });

  test('the storage key is recreated instead of crashing startup', () async {
    final _RestoredFromBackup store = _RestoredFromBackup();
    await EncryptionHelper(secureStorage: store).getHiveCipher();
    expect(store.data['hive_encryption_key'] ?? store.data.values.single, isNotEmpty);
  });
}
