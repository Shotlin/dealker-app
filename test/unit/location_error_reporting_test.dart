import 'package:dealker_app/features/location/presentation/providers/location_prompt_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('browser location errors do not require native Firebase', () async {
    await reportLocationError(StateError('location failed'), StackTrace.current, reason: 'test', isWeb: true);
  });
}
