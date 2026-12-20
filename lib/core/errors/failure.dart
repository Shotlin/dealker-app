sealed class Failure {
  const Failure({required this.message});

  final String message;
}

class NetworkFailure extends Failure {
  const NetworkFailure({required super.message});
}

class ServerFailure extends Failure {
  const ServerFailure({required super.message});
}

/// POST /orders refused with 409 PRICE_CHANGED: the amount the server would charge (or the cart) differs from what the
/// customer confirmed. Nothing was created. [newTotal] / [cartVersion] describe the fresh bill.
class PriceChangedFailure extends ServerFailure {
  const PriceChangedFailure({
    required super.message,
    this.newTotal,
    this.cartVersion,
  });

  final double? newTotal;
  final int? cartVersion;
}

/// POST /orders/:id/reorder refused with 409 AUCTION_ORDER_NO_REORDER: an auction order can only be paid again from
/// the auction itself (never re-added to the cart at the shop price).
class AuctionOrderNoReorderFailure extends ServerFailure {
  const AuctionOrderNoReorderFailure({required super.message});
}

class AuthFailure extends Failure {
  const AuthFailure({required super.message});
}

class NotFoundFailure extends Failure {
  const NotFoundFailure({required super.message});
}

class ValidationFailure extends Failure {
  const ValidationFailure({required super.message, this.errors});

  final List<String>? errors;
}

class RateLimitFailure extends Failure {
  const RateLimitFailure({required super.message, this.resetAt});

  final DateTime? resetAt;
}

class CacheFailure extends Failure {
  const CacheFailure({required super.message});
}

class UnknownFailure extends Failure {
  const UnknownFailure({required super.message});
}
