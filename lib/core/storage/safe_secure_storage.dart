import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:dealker_app/core/diagnostics/remote_diagnostics.dart';

/// Secure-storage reads and writes that survive data the phone can no longer decrypt.
///
/// Android Auto Backup restores the app's saved files on a reinstall or a new phone, but
/// not the Keystore key that decrypts them. Every read then threw `BAD_DECRYPT`, startup
/// stopped before the first screen and the app sat on the splash (2026-12-19). Here an
/// unreadable store is wiped once and the call carries on: the user is signed out once,
/// instead of the app never opening.
///
/// The plugin's own `resetOnError` is not used: it returns the text "Data has been reset"
/// as the value, which would be taken for a token or key.
class SafeSecureStorage {
  SafeSecureStorage(this._storage);

  final FlutterSecureStorage _storage;
  static bool _resetDone = false;

  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } on PlatformException catch (e) {
      await _reset('read', key, e);
      try {
        return await _storage.read(key: key);
      } on PlatformException {
        return null;
      }
    }
  }

  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } on PlatformException catch (e) {
      await _reset('write', key, e);
      try {
        await _storage.write(key: key, value: value);
      } on PlatformException catch (e2) {
        RemoteDiagnostics.error('secure_storage_write_failed', e2);
      }
    }
  }

  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } on PlatformException catch (e) {
      await _reset('delete', key, e);
    }
  }

  Future<void> deleteAll() async {
    try {
      await _storage.deleteAll();
    } on PlatformException catch (e) {
      RemoteDiagnostics.error('secure_storage_delete_all_failed', e);
    }
  }

  Future<void> _reset(String op, String key, PlatformException e) async {
    RemoteDiagnostics.log('secure_storage_reset', level: 'warn', data: <String, dynamic>{
      'op': op,
      'key': key,
      'firstThisLaunch': !_resetDone,
      'error': (e.message ?? e.code).split('\n').first,
    });
    _resetDone = true;
    try {
      await _storage.deleteAll();
    } on PlatformException catch (e2) {
      RemoteDiagnostics.error('secure_storage_delete_all_failed', e2);
    }
  }
}
