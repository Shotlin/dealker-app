import 'package:dealker_app/features/payments/presentation/service/web_checkout_outcome.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('failure followed by retry success is not reported as cancelled', () {
    final tracker = WebCheckoutOutcome();
    tracker.recordFailure();
    expect(tracker.completeSuccess(), isTrue);
    expect(tracker.dismiss(), WebCheckoutDismissal.ignored);
  });
  test('dismissal after failure is ambiguous', () {
    final tracker = WebCheckoutOutcome();
    tracker.recordFailure();
    expect(tracker.dismiss(), WebCheckoutDismissal.unknown);
    expect(tracker.dismiss(), WebCheckoutDismissal.ignored);
  });
  test('dismissal without a failure is a cancellation', () {
    final tracker = WebCheckoutOutcome();
    expect(tracker.dismiss(), WebCheckoutDismissal.cancelled);
    expect(tracker.completeSuccess(), isFalse);
  });
}
