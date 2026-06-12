/// Abstraction for card / wallet gateways (Stripe, CMI, etc.). School cash fees
/// still go through [FeesRepository.recordPayment]; this is for future online checkout.
abstract class PaymentService {
  /// Hosted checkout or PaymentIntent — implement per gateway.
  Future<void> startOnlineCheckout({
    required String amountMinorUnits,
    required String currency,
    Map<String, String>? metadata,
  });
}

/// Default no-op until Stripe keys and backend endpoints are wired.
class NoOpPaymentService implements PaymentService {
  @override
  Future<void> startOnlineCheckout({
    required String amountMinorUnits,
    required String currency,
    Map<String, String>? metadata,
  }) async {}
}
