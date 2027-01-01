
import 'dart:convert';
import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/application_provider.dart';
import 'package:nimo/providers/user_provider.dart';
import 'package:provider/provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:nimo/staging/nimo_staging_api.dart';
import 'package:nimo/staging/nimo_razorpay_checkout.dart';

// Razorpay Constants
class RazorpayConstants {
  static const String keyId = "rzp_live_7v8F9i7HPuzZmw";
}

class RazorpayPayment extends StatefulWidget {
  const RazorpayPayment({
    super.key,
    required this.amount,
    this.application,
    this.referAmount,
    this.addPaymentToWallet = false,
  });

  final int amount;
  final ApplicationModal? application;
  final double? referAmount;
  final bool addPaymentToWallet;

  @override
  State<RazorpayPayment> createState() => _RazorpayPaymentState();
}

class _RazorpayPaymentState extends State<RazorpayPayment> {
  bool isSuccess = false;
  bool isProcessing = true; // to manage the loading indicator
  String paymentId = '';
  String errorMessage = ''; // to display error messages
  late Razorpay _razorpay;
  String? orderId;
  NimoRazorpayCheckout? _stagingCheckout;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);

    log("message ${widget.amount} ---- ${widget.addPaymentToWallet}");
    pay();
  }

  @override
  void dispose() {
    _stagingCheckout?.dispose();
    _razorpay.clear();
    super.dispose();
  }

  Future<String> createFirebasePaymentDocument() async {
    final docRef = FirebaseFirestore.instance.collection('payments').doc();
    await docRef.set({
      'amount': widget.amount,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    return docRef.id; // Return the document ID (payment ID)
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    if (const bool.fromEnvironment('NIMO_STAGING_BUILD', defaultValue: false)) {
      if (!mounted) return;
      setState(() {
        isSuccess = true;
        isProcessing = false;
        paymentId = response.paymentId ?? '';
        errorMessage = 'पेमेंट मिळाले आहे. सर्व्हर पडताळणी सुरू आहे.';
      });
      return;
    }
    final userDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(FirebaseAuth.instance.currentUser!.uid);

    setState(() {
      isSuccess = true;
      isProcessing = false; // Stop loading when payment is complete
      paymentId = response.paymentId ?? '';
    });

    // Update payment status in Firestore
    if (orderId != null) {
      await FirebaseFirestore.instance
          .collection('payments')
          .doc(orderId)
          .update(
        {
          'status': 'completed',
          'completedAt': FieldValue.serverTimestamp(),
          "userId": Provider.of<UserProv>(context, listen: false)
              .currentUserDetails
              .id,
          "name": Provider.of<UserProv>(context, listen: false)
              .currentUserDetails
              .name,
          "phoneNo": Provider.of<UserProv>(context, listen: false)
              .currentUserDetails
              .phoneNo,
          "email": Provider.of<UserProv>(context, listen: false)
              .currentUserDetails
              .emailId,
          "address": Provider.of<UserProv>(context, listen: false)
              .currentUserDetails
              .district,
          "paymentId": response.paymentId,
          "razorpayPaymentId": response.paymentId,
          "signature": response.signature,
        },
      );
    }

    if (widget.addPaymentToWallet == false && widget.application != null) {
      await FirebaseFirestore.instance
          .collection('applications')
          .doc(widget.application!.id)
          .update({"status": "completed"});

      final referAmount = widget.referAmount ?? 0.0;
      if (referAmount > 0) {
        final userSnapshot = await userDoc.get();
        if (userSnapshot.exists) {
          final currentReferAmount =
              userSnapshot.data()?['referalAmount'] ?? 0.0;
          if (currentReferAmount >= referAmount) {
            await userDoc.update({
              'referalAmount': currentReferAmount - referAmount,
            });
          } else {
            print("Insufficient referral balance to deduct.");
          }
        } else {
          print("User document not found for referral deduction.");
        }
      }
    } else {
      final uid =
          Provider.of<UserProv>(context, listen: false).currentUserDetails.id;
      FirebaseFirestore.instance.collection('users').doc(uid).update({
        'wallet.balance': widget.amount,
      });
    }
    print("Payment verified: ${response.paymentId}");
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    if (const bool.fromEnvironment('NIMO_STAGING_BUILD', defaultValue: false)) {
      if (!mounted) return;
      setState(() {
        isProcessing = false;
        errorMessage = 'पेमेंट अयशस्वी: ${response.message ?? 'कृपया पुन्हा प्रयत्न करा.'}';
      });
      return;
    }
    setState(() {
      isProcessing = false;
      errorMessage = "Payment failed: ${response.message}"; // Display the error
    });

    print(response.message);
    print("Error while making payment");

    // Update Firestore with failed status
    if (orderId != null) {
      FirebaseFirestore.instance.collection('payments').doc(orderId).update({
        'status': 'failed',
        'failedAt': FieldValue.serverTimestamp(),
        "userId":
            Provider.of<UserProv>(context, listen: false).currentUserDetails.id,
        "name": Provider.of<UserProv>(context, listen: false)
            .currentUserDetails
            .name,
        "phoneNo": Provider.of<UserProv>(context, listen: false)
            .currentUserDetails
            .phoneNo,
        "email": Provider.of<UserProv>(context, listen: false)
            .currentUserDetails
            .emailId,
        "address": Provider.of<UserProv>(context, listen: false)
            .currentUserDetails
            .district,
        "errorCode": response.code,
        "errorMessage": response.message,
      });
    }
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    print("External wallet selected: ${response.walletName}");
  }

  Future<String> createFirebaseOrderId() async {
    String firebaseOrderId = await createFirebasePaymentDocument();
    orderId = firebaseOrderId;
    return firebaseOrderId;
  }

  pay() async {
    if (const bool.fromEnvironment('NIMO_STAGING_BUILD', defaultValue: false)) {
      try {
        if (!widget.addPaymentToWallet && (widget.application?.id.isNotEmpty != true)) {
          throw const NimoApiException('अर्ज क्रमांक उपलब्ध नाही.');
        }
        final api = NimoStagingApi();
        final order = await api.createRazorpayOrder(
          kind: widget.addPaymentToWallet ? 'wallet_topup' : 'application',
          amountRupees: widget.addPaymentToWallet ? widget.amount : null,
          applicationId: widget.addPaymentToWallet ? null : widget.application?.id,
        );
        _stagingCheckout?.dispose();
        _stagingCheckout = NimoRazorpayCheckout(
          onSuccess: (response) => _handlePaymentSuccess(response),
          onFailure: (response) => _handlePaymentError(response),
          onExternalWallet: _handleExternalWallet,
        );
        await _stagingCheckout!.openOrder(
          order,
          description: widget.addPaymentToWallet ? 'NiMo Wallet Top-up' : 'NiMo Service Payment',
        );
      } catch (error) {
        if (!mounted) return;
        setState(() {
          isProcessing = false;
          errorMessage = 'पेमेंट सुरू झाले नाही: $error';
        });
      }
      return;
    }
    try {
      String firebaseOrderId = await createFirebaseOrderId();

      final userProvider = Provider.of<UserProv>(context, listen: false);
      final user = userProvider.currentUserDetails;

      var options = {
        'key': RazorpayConstants.keyId,
        'amount': widget.amount * 100, // Amount in paisa
        'name': 'Nimo App',
        'description': widget.addPaymentToWallet
            ? 'Add money to wallet'
            : 'Application payment',
        'receipt': firebaseOrderId,
        'prefill': {
          'contact': user.phoneNo ?? '+917737366393',
          'email': user.emailId ?? 'mahaonline8@gmail.com',
          'name': user.name ?? 'Nimo User',
        },
        'theme': {
          'color': '#D100DD',
        }
      };

      _razorpay.open(options);
    } catch (e) {
      setState(() {
        isProcessing = false;
        errorMessage = "Error initializing payment: $e";
      });
      print("Error in pay(): $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Razorpay Payment'),
        backgroundColor: myPrimaryColor,
      ),
      body: Center(
        child: isProcessing
            ? const CircularProgressIndicator()
            : isSuccess
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle,
                          color: Colors.green, size: 100),
                      const SizedBox(height: 20),
                      Text(
                          const bool.fromEnvironment('NIMO_STAGING_BUILD', defaultValue: false)
                              ? 'पेमेंट पडताळणी सुरू आहे'
                              : 'Payment Complete',
                          style: const TextStyle(
                              fontSize: 24, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      if (const bool.fromEnvironment('NIMO_STAGING_BUILD', defaultValue: false))
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 24),
                          child: Text('पेमेंटची अंतिम खात्री सर्व्हरकडून झाल्यानंतरच अर्ज / Wallet अपडेट होईल.', textAlign: TextAlign.center),
                        ),
                      const SizedBox(height: 10),
                      Text('Payment ID: $paymentId',
                          style: const TextStyle(fontSize: 16)),
                      const SizedBox(height: 30),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            isSuccess = false;
                          });
                          Navigator.pop(context);
                        },
                        style: const ButtonStyle(
                            backgroundColor:
                                MaterialStatePropertyAll(myPrimaryColor)),
                        child: const Text(
                          'Go Back',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error, color: Colors.red, size: 100),
                      const SizedBox(height: 20),
                      Text(errorMessage,
                          style:
                              const TextStyle(fontSize: 18, color: Colors.red)),
                      const SizedBox(height: 30),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            isProcessing = true; // Retry the payment process
                            errorMessage = '';
                          });
                          pay();
                        },
                        style: const ButtonStyle(
                            backgroundColor:
                                MaterialStatePropertyAll(myPrimaryColor)),
                        child: const Text('Retry Payment',
                            style: TextStyle(color: Colors.white)),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: const ButtonStyle(
                            backgroundColor:
                                MaterialStatePropertyAll(Colors.grey)),
                        child: const Text('Go Back'),
                      ),
                    ],
                  ),
      ),
    );
  }
}
