import 'package:dealker_app/features/location/data/guest_storefront_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  test('guest web startup does not trigger a new location permission request', () {
    expect(shouldRequestGuestLocation(isWeb: true, permission: LocationPermission.denied), isFalse);
    expect(shouldRequestGuestLocation(isWeb: false, permission: LocationPermission.denied), isTrue);
    expect(shouldRequestGuestLocation(isWeb: false, permission: LocationPermission.whileInUse), isFalse);
  });
}
