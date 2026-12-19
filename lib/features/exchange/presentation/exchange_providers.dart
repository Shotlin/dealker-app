import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dealker_app/core/di/providers.dart';
import 'package:dealker_app/core/utils/last_coords.dart';
import 'package:dealker_app/features/exchange/data/exchange_models.dart';
import 'package:dealker_app/features/exchange/data/exchange_repository.dart';
import 'package:dealker_app/features/shops/presentation/providers/shop_distance_provider.dart';

final Provider<ExchangeRepository> exchangeRepositoryProvider =
    Provider<ExchangeRepository>(
  (Ref ref) => ExchangeRepository(ref.watch(dioClientProvider)),
);

final FutureProvider<ExchangeSummary> exchangeSummaryProvider =
    FutureProvider<ExchangeSummary>(
  (Ref ref) => ref.watch(exchangeRepositoryProvider).summary(),
);

final FutureProvider<List<ExchangeModel>> exchangeCatalogProvider =
    FutureProvider.autoDispose<List<ExchangeModel>>(
  (Ref ref) => ref.watch(exchangeRepositoryProvider).catalog(),
);

/// Plain view of the public summary (never throws — a failed call just hides the product-page card).
class ExchangeSummaryView {
  const ExchangeSummaryView({required this.enabled, required this.maxValue});
  final bool enabled;
  final double maxValue;
}

final Provider<ExchangeSummaryView> exchangeSummaryViewProvider =
    Provider<ExchangeSummaryView>((Ref ref) {
  final ExchangeSummary? s = ref.watch(exchangeSummaryProvider).asData?.value;
  return ExchangeSummaryView(
    enabled: s?.enabled ?? false,
    maxValue: s?.maxValue ?? 0,
  );
});

/// Re-run this provider when the saved device location changes (guests are located by the device).
void _refreshOnDeviceMove(Ref ref) {
  void again() => ref.invalidateSelf();
  lastCoordsVersion.addListener(again);
  ref.onDispose(() => lastCoordsVersion.removeListener(again));
}

/// Is a vendor exchange offer live near this customer (default 5 km)? Drives the home "Exchange" chip.
/// Re-asks whenever the customer's pinned address changes (log in/out, new default address), so the chip
/// never keeps the answer for a place the customer has left.
final exchangeNearbyProvider = FutureProvider<bool>((Ref ref) {
  ref.watch(shopOriginProvider);
  _refreshOnDeviceMove(ref);
  return ref.watch(exchangeRepositoryProvider).nearby();
});

/// Is exchange offered on this product? A failed call just hides the card (never throws into the UI).
final exchangeForProductProvider =
    FutureProvider.autoDispose.family<ExchangeOffer, String>(
  (Ref ref, String productId) async {
    // The answer depends on where the customer is (5 km rule) — re-ask when the pinned address changes.
    ref.watch(shopOriginProvider);
    _refreshOnDeviceMove(ref);
    try {
      return await ref.watch(exchangeRepositoryProvider).forProduct(productId);
    } catch (_) {
      return ExchangeOffer.none;
    }
  },
);

final exchangeOptionsProvider =
    FutureProvider.autoDispose.family<ExchangeOptions, String>(
  (Ref ref, String productId) =>
      ref.watch(exchangeRepositoryProvider).options(productId),
);

/// The exchange applied to this product right now (null when none). A failed call just shows "none".
final appliedExchangeProvider =
    FutureProvider.autoDispose.family<AppliedExchange?, String>(
  (Ref ref, String productId) async {
    try {
      final List<AppliedExchange> l =
          await ref.watch(exchangeRepositoryProvider).applied(productId: productId);
      return l.isEmpty ? null : l.first;
    } catch (_) {
      return null;
    }
  },
);
