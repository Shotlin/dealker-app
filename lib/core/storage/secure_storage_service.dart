import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:dealker_app/core/constants/storage_keys.dart';
import 'package:dealker_app/core/storage/safe_secure_storage.dart';

class SecureStorageService {
  SecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock,
              ),
            );

  final FlutterSecureStorage _storage;
  late final SafeSecureStorage _safe = SafeSecureStorage(_storage);

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _safe.write(StorageKeys.accessToken, accessToken);
    await _safe.write(StorageKeys.refreshToken, refreshToken);
  }

  Future<String?> getAccessToken() {
    return _safe.read(StorageKeys.accessToken);
  }

  Future<String?> getRefreshToken() {
    return _safe.read(StorageKeys.refreshToken);
  }

  Future<void> saveUserId(String userId) {
    return _safe.write(StorageKeys.userId, userId);
  }

  Future<String?> getUserId() {
    return _safe.read(StorageKeys.userId);
  }

  Future<void> clearAll() {
    return _safe.deleteAll();
  }
}
