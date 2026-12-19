import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:dealker_app/core/constants/storage_keys.dart';
import 'package:dealker_app/core/storage/safe_secure_storage.dart';

class EncryptionHelper {
  EncryptionHelper({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock,
              ),
            );

  final FlutterSecureStorage _secureStorage;
  late final SafeSecureStorage _safe = SafeSecureStorage(_secureStorage);

  Future<HiveAesCipher> getHiveCipher() async {
    final base64Key = await _safe.read(StorageKeys.hiveEncryptionKey);

    if (base64Key == null || base64Key.isEmpty) {
      final newKey = _generateKey();
      await _safe.write(StorageKeys.hiveEncryptionKey, base64Encode(newKey),
      );
      return HiveAesCipher(newKey);
    }

    List<int> decoded;
    try {
      decoded = base64Decode(base64Key);
    } on FormatException {
      decoded = const <int>[];
    }
    if (decoded.length != 32) {
      final newKey = _generateKey();
      await _safe.write(StorageKeys.hiveEncryptionKey, base64Encode(newKey),
      );
      return HiveAesCipher(newKey);
    }

    return HiveAesCipher(Uint8List.fromList(decoded));
  }

  Uint8List _generateKey() {
    final random = Random.secure();
    final values = List<int>.generate(32, (_) => random.nextInt(256));
    return Uint8List.fromList(values);
  }
}
