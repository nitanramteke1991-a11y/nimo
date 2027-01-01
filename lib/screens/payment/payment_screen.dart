import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/application_provider.dart';
import 'package:nimo/staging/nimo_razorpay_checkout.dart';
import 'package:nimo/staging/nimo_staging_api.dart';

class RazorpayPayment extends StatefulWidget {
  const RazorpayPayment({
    super.key,
    required this.amount,
    this.application,
    this.referAmount,
    this.addPaymentToWallet = false,
    this.subscriptionPlanId,
  });

  final int amount;
  final ApplicationModal? application;
  final double? referAmount;
  final bool addPaymentToWallet;
  final String? subscriptionPlanId;

  @override
  State<RazorpayPayment> createState() => _RazorpayPaymentState();
}

class _RazorpayPaymentState extends State<RazorpayPayment> {
  final NimoStagingApi _api = NimoStagingApi();
  NimoRazorpayCheckout? _checkout;
  bool _isProcessing = true;
  bool _isSuccess = false;
  String _message = 'पेमेंट ऑर्डर तयार करत आहोत...';
  String? _paymentId;
  String? _orderId;
  int? _walletBalanceBeforePaise;

  bool get _isWalletTopUp => widget.addPaymentToWallet;
  bool get _isSubscription => widget.subscriptionPlanId != null;

  @override
  void initState() {
    super.initState();
    _checkout = NimoRazorpayCheckout(
      onSuccess: _handlePaymentSuccess,
      onFailure: _handlePaymentFailure,
    );
    _startPayment();
  }

  @override
  void dispose() {
    _checkout?.dispose();
    _api.dispose();
    super.dispose();
  }

  Future<void> _startPayment() async {
    if (!mounted) return;
    setState(() {
      _isProcessing = true;
      _isSuccess = false;
      _message = 'पेमेंट ऑर्डर तयार करत आहोत...';
    });
    try {
      if (_isWalletTopUp) {
        final wallet = await _api.getMyWallet();
        _walletBalanceBeforePaise = (wallet['balancePaise'] as num?)?.toInt() ?? 0;
      }
      final applicationId = widget.application?.id;
      if (!_isWalletTopUp && !_isSubscription &&
          (applicationId == null || applicationId.isEmpty)) {
        throw const NimoApiException('अर्जाची माहिती उपलब्ध नाही.');
      }
      final kind = _isWalletTopUp ? 'wallet_topup' :
          _isSubscription ? 'subscription' : 'application';
      final order = await _api.createRazorpayOrder(
        kind: kind,
        amountRupees: _isWalletTopUp ? widget.amount : null,
        planId: widget.subscriptionPlanId,
        applicationId: (!_isWalletTopUp && !_isSubscription) ? applicationId : null,
      );
      _orderId = order['orderId'] as String?;
      if (_orderId == null || _orderId!.isEmpty) {
        throw const NimoApiException('पेमेंट ऑर्डर मिळाला नाही.');
      }
      await _checkout!.openOrder(
        order,
        description: _isWalletTopUp ? 'NiMo Wallet Top-up' :
            _isSubscription ? 'NiMo Subscription' : 'NiMo Service Payment',
      );
      if (mounted) setState(() => _message = 'Razorpay मध्ये पेमेंट पूर्ण करा.');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _message = error is NimoApiException ? error.message : 'पेमेंट सुरू करता आले नाही.';
      });
    }
  }

  Future<bool> _verifyOnServer() async {
    if (_isSubscription) {
      final result = await _api.getMySubscription();
      final current = result['current'];
      final history = (result['history'] as List? ?? const [])
          .whereType<Map>();
      final matchingPayment = history.any((payment) =>
          payment['providerOrderId'] == _orderId &&
          payment['status'] == 'captured');
      return matchingPayment && current is Map &&
          current['planId'] == widget.subscriptionPlanId &&
          current['paymentStatus'] == 'paid' &&
          current['status'] == 'active';
    }
    final payments = await _api.getMyPayments();
    final matchingPayment = payments.any((payment) =>
        payment['provider_order_id'] == _orderId &&
        payment['status'] == 'captured' &&
        (_isWalletTopUp
            ? payment['application_id'] == null
            : payment['application_id'] == widget.application?.id));
    if (!matchingPayment) return false;
    if (_isWalletTopUp) {
      final wallet = await _api.getMyWallet();
      final current = (wallet['balancePaise'] as num?)?.toInt() ?? 0;
      return current >= (_walletBalanceBeforePaise ?? current) + widget.amount * 100;
    }
    return true;
  }

  Future<void> _handlePaymentSuccess(PaymentSuccessResponse response) async {
    if (!mounted) return;
    setState(() {
      _isProcessing = true;
      _message = 'पेमेंटची सर्व्हरकडून खात्री करत आहोत...';
      _paymentId = response.paymentId;
    });
    // Only server-side webhook-confirmed entitlements/balance count as success.
    for (var attempt = 0; attempt < 15; attempt++) {
      await Future<void>.delayed(const Duration(seconds: 2));
      if (!mounted) return;
      try {
        if (await _verifyOnServer()) {
          if (!mounted) return;
          setState(() {
            _isProcessing = false;
            _isSuccess = true;
            _message = 'पेमेंट यशस्वी झाले!';
          });
          return;
        }
      } catch (_) {
        // Keep waiting for webhook delivery or a transient API recovery.
      }
    }
    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      _message = 'पेमेंट मिळाले असू शकते; सर्व्हरची पुष्टी अजून आलेली नाही. कृपया Wallet / Subscription / अर्ज स्थिती तपासा. पुन्हा पेमेंट करू नका.';
    });
  }

  void _handlePaymentFailure(PaymentFailureResponse response) {
    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      _message = 'पेमेंट पूर्ण झाले नाही. ${response.message ?? 'कृपया पुन्हा प्रयत्न करा.'}';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('पेमेंट'), backgroundColor: myPrimaryColor),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_isProcessing) const CircularProgressIndicator()
              else Icon(_isSuccess ? Icons.check_circle : Icons.info_outline,
                  color: _isSuccess ? Colors.green : Colors.orange, size: 76),
              const SizedBox(height: 20),
              Text(_message, textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 17)),
              if (_paymentId != null) ...[
                const SizedBox(height: 12),
                SelectableText('Payment ID: $_paymentId'),
              ],
              const SizedBox(height: 28),
              if (_isSuccess)
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('पुढे जा'),
                )
              else if (!_isProcessing)
                ElevatedButton(onPressed: _startPayment,
                    child: const Text('पुन्हा प्रयत्न करा'))
              else
                TextButton(onPressed: () => Navigator.pop(context),
                    child: const Text('मागे जा')),
            ],
          ),
        ),
      ),
    );
  }
}
