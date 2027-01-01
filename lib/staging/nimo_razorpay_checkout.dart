import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'nimo_staging_api.dart';

/// Opens a server-created Razorpay order. Payment callbacks are informational;
/// entitlement and wallet balance must be refreshed from the authenticated API.
class NimoRazorpayCheckout {
  NimoRazorpayCheckout({
    required this.onSuccess,
    required this.onFailure,
    this.onExternalWallet,
  }) {
    _razorpay = Razorpay()
      ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _success)
      ..on(Razorpay.EVENT_PAYMENT_ERROR, _failure)
      ..on(Razorpay.EVENT_EXTERNAL_WALLET, _externalWallet);
  }

  final void Function(PaymentSuccessResponse response) onSuccess;
  final void Function(PaymentFailureResponse response) onFailure;
  final void Function(ExternalWalletResponse response)? onExternalWallet;
  late final Razorpay _razorpay;

  void _success(PaymentSuccessResponse response) => onSuccess(response);
  void _failure(PaymentFailureResponse response) => onFailure(response);
  void _externalWallet(ExternalWalletResponse response) => onExternalWallet?.call(response);

  Future<void> openOrder(Map<String, dynamic> order, {String description = 'NiMo payment'}) async {
    final key = order['keyId'];
    final orderId = order['orderId'];
    final amount = order['amount'];
    if (key is! String || orderId is! String || amount is! int || amount <= 0) {
      throw const NimoApiException('Razorpay ऑर्डरची माहिती चुकीची आहे.');
    }
    _razorpay.open({
      'key': key,
      'order_id': orderId,
      'amount': amount,
      'currency': order['currency'] ?? 'INR',
      'name': 'NiMo',
      'description': description,
      'theme': {'color': '#D100DD'},
    });
  }

  void dispose() => _razorpay.clear();
}
