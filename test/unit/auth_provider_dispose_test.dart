import 'package:dealker_app/features/auth/presentation/providers/auth_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
      'disposing authentication cleans up its socket without reading providers',
      () {
    final container = ProviderContainer();
    container.read(authStateProvider);
    expect(container.dispose, returnsNormally);
  });
}
