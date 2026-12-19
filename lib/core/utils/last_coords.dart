import 'dart:async';

import 'package:flutter/foundation.dart' show ValueNotifier, kIsWeb;
import 'package:geolocator/geolocator.dart';

import 'package:dealker_app/core/constants/storage_keys.dart';
import 'package:dealker_app/core/storage/hive_service.dart';

/// Remembers the device's last known coordinates so local-only offers (exchange within a few km of a
/// vendor) can be decided by the server. Signed-in customers are located by their saved address instead.
/// Bumped when the saved device location moves by more than ~100 m, so local offers can re-ask the server.
final ValueNotifier<int> lastCoordsVersion = ValueNotifier<int>(0);

Future<void> saveLastCoords(double lat, double lng) async {
  final Map<String, double> before = lastCoords();
  final bool moved = before.isEmpty ||
      (before['lat']! - lat).abs() > 0.001 ||
      (before['lng']! - lng).abs() > 0.001;
  try {
    await HiveService.settingsBox.put(StorageKeys.lastLat, lat);
    await HiveService.settingsBox.put(StorageKeys.lastLng, lng);
    if (moved) lastCoordsVersion.value++;
  } catch (_) {
    // Best effort — a missing location just hides local offers.
  }
}

/// `{lat, lng}` when known, else empty — spread into a query map or request body.
Map<String, double> lastCoords() {
  try {
    final Object? lat = HiveService.settingsBox.get(StorageKeys.lastLat);
    final Object? lng = HiveService.settingsBox.get(StorageKeys.lastLng);
    if (lat is num && lng is num) {
      return <String, double>{'lat': lat.toDouble(), 'lng': lng.toDouble()};
    }
  } catch (_) {}
  return const <String, double>{};
}

/// [lastCoords], or — when nothing is stored yet and location permission is ALREADY granted — the OS's
/// cached last-known position (instant: no GPS fix, never shows a permission prompt). Saved for next time.
/// Without this a customer who skipped the location sheet never saw a local exchange offer.
Future<Map<String, double>> currentCoords() async {
  final Map<String, double> known = lastCoords();
  if (known.isNotEmpty || kIsWeb) return known;
  try {
    final LocationPermission p = await Geolocator.checkPermission();
    if (p != LocationPermission.always && p != LocationPermission.whileInUse) {
      return known;
    }
    final Position? pos = await Geolocator.getLastKnownPosition()
        .timeout(const Duration(milliseconds: 800));
    if (pos == null) return known;
    unawaited(saveLastCoords(pos.latitude, pos.longitude));
    return <String, double>{'lat': pos.latitude, 'lng': pos.longitude};
  } catch (_) {
    return known;
  }
}
