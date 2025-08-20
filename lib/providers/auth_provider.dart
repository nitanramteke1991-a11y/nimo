import 'dart:async';
import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/main.dart';
import 'package:nimo/providers/user_provider.dart';
import 'package:nimo/screens/login/otp_verification_screen.dart';
import 'package:nimo/screens/splashscreen/splash_screen.dart';
import 'package:provider/provider.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class UserAuth with ChangeNotifier {
  String verificationID = '';
  String loginTimeName = '';
  String loginTimeEmial = '';
  String loginPhoneNumber = '';
  String loginPincode = '';
  String loginreferalCode = '';
  String loginDistrict = '';
  bool isThisNewUser = false;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool otpSent = false;
  int maxTimerValue = 60;
  String errorMesage = 'Something went Wrong!\nPlease try again later';
  Map aboutData = {};

  updateLoginDetails({name, email, pincode, district, referalCode}) {
    debugPrint("Login details changed");
    loginTimeName = name;
    loginTimeEmial = email;
    loginDistrict = district;
    loginPincode = pincode;
    loginreferalCode = referalCode ?? "";
    notifyListeners();
  }

  Future<bool> isNewUser(phoneNo) async {
    bool istrue = true;
    await FirebaseFirestore.instance
        .collection('auth')
        .where('phoneNo', isEqualTo: phoneNo)
        .where('isDeactivate', isEqualTo: false)
        .get()
        .then((value) {
      debugPrint('${value.docs.length} user found');
      if (value.docs.isNotEmpty) {
        istrue = false;
      }
    });
    return istrue;
  }

  Future<void> signin({context, phone, isResendRequest = false}) async {
    loadingSnacbar(context);

    await _auth.verifyPhoneNumber(
      phoneNumber: "+91$phone",
      verificationCompleted: (PhoneAuthCredential credential) async {},
      verificationFailed: (FirebaseAuthException e) {
        // if (e.code == 'invalid-phone-number') {
        Navigator.pop(context);
        debugPrint('e code : ${e.code}');
        // MySnackBar(context, e.message);
        if (e.code == "network-request-failed") {
          errorMesage = AppLocalizations.of(context)!.unableToconnectInternet;
        } else if (e.code == "invalid-phone-number") {
          errorMesage = AppLocalizations.of(context)!.invalidFormatofPhoneNumber;
        } else {
          errorMesage = e.code;
        }

        // }\Exception(e);
        showMyDialoge(
            onYes: () {
              Navigator.pop(context);
            },
            no: '',
            yes: AppLocalizations.of(context)!.okay,
            context: context,
            content: Text(errorMesage.toString()));
        throw (e);

        // Handle other errors
      },
      codeSent: (String verificationId, int? resendToken) async {
        debugPrint("\nVerificationId = $verificationId\n");
        verificationID = verificationId;
        Navigator.pop(context);
        if (!isResendRequest) {
          Navigator.push(
              context,
              CupertinoPageRoute(
                  builder: (ctx) => OTPverificationScreen(
                        phoneNO: phone,
                      )));
        } else {
          mySnackBar(context, AppLocalizations.of(context)!.otpSent);
        }

        startCountDown();
        notifyListeners();
      },
      timeout: const Duration(seconds: 30),
      codeAutoRetrievalTimeout: (String verificationId) {
        // Auto-resolution timed out...
      },
    );
  }

  Future<void> verifityOtp(otp, phonenumber, context) async {
    final pref = await SharedPreferences.getInstance();
    PhoneAuthCredential credential = PhoneAuthProvider.credential(verificationId: verificationID, smsCode: otp);
    await _auth.signInWithCredential(credential).then((result) async {
      debugPrint("result : $result");
      pref.setBool('islogin', true);
      if (result.additionalUserInfo!.isNewUser) {
        isThisNewUser = true;
        loginPhoneNumber = phonenumber;
        notifyListeners();
      }
    });
  }

  Future<void> logOutUser() async {
    final prefs = await SharedPreferences.getInstance();

    prefs.setBool('islogin', false).then((_) async {
      await FirebaseAuth.instance.signOut();
    });

    otpSent = false;

    notifyListeners();
  }

  Future<void> changeAuthStatus(context) async {
    String uid = Provider.of<UserProv>(context, listen: false).currentUserDetails.id!;
    await FirebaseFirestore.instance.collection('auth').doc(uid).update({'isDeactivate': true});

    await FirebaseFirestore.instance.collection('users').doc(uid).update({'isDeactivate': true});
  }

  void startCountDown() {
    maxTimerValue = 60;
    notifyListeners();
    Timer.periodic(const Duration(seconds: 1), (timer) {
      if (maxTimerValue > 0) {
        maxTimerValue = maxTimerValue - 1;
      } else {
        timer.cancel();
      }
      notifyListeners();
    });
  }

  Future<void> uploadAuthDetails(phoneNumber, isnewUser) async {
    debugPrint('\nUploading data\n');
    final uid = FirebaseAuth.instance.currentUser!.uid;

    final fireStore = FirebaseFirestore.instance;
    if (isnewUser) {
      await fireStore.collection('auth').doc(uid).set({
        'name': loginTimeName,
        'email': loginTimeEmial,
        'phoneNo': "+91$phoneNumber",
        'isDeactivate': false,
        'createdAt': DateTime.now(),
        'loginMode': 'otp',
        'role': 'user',
        'district': loginDistrict,
        'pincode': loginPincode
      });
    }

    await fireStore.collection('users').doc(uid).set({
      'phoneNo': "$phoneNumber",
      'isDeactivate': false,
      if (loginTimeName != '') 'name': loginTimeName,
      if (loginTimeEmial != '') 'emailId': loginTimeEmial,
      if (loginDistrict != '') 'district': loginDistrict,
      if (loginPincode != '') 'pincode': loginPincode,
    }, SetOptions(merge: true));
    if (isnewUser) {
      final referralCode = generateReferralCode();
      await fireStore.collection('users').doc(uid).set({
        'createdAt': DateTime.now(),
        'referralCode': referralCode,
        'referalAmount': "0",
        "wallet": {
          "balance": 0,
        }
      }, SetOptions(merge: true));
    }
  }

  Future<void> processReferralCode(String referralCode, String uid) async {
    final FirebaseFirestore firestore = FirebaseFirestore.instance;

    try {
      final querySnapshot = await firestore.collection('users').where('referralCode', isEqualTo: referralCode).get();
      if (querySnapshot.docs.isNotEmpty) {
        final referredUser = querySnapshot.docs.first;
        log("message ${referredUser.toString()}");
        final referredUserId = referredUser.id;
        log("referredUserId ${referredUserId.toString()}");

        // Update wallet balances
        await firestore.collection('users').doc(referredUserId).update({
          'referalAmount': FieldValue.increment(100),
        });

        await firestore.collection('users').doc(uid).set({
          'referalAmount': FieldValue.increment(50),
          'referredBy': referralCode,
        }, SetOptions(merge: true));
      } else {
        log("Referral code not found");
      }
    } catch (e) {
      log("Error processing referral code: $e");
    }
  }

  Future<void> deletUser(context) async {
    showMyDialoge(
      context: context,
      no: AppLocalizations.of(context)!.cancel,
      yes: AppLocalizations.of(context)!.delete,
      content: Text(AppLocalizations.of(context)!.deleteWarning),
      onYes: () async {
        Navigator.pop(context);
        loadingSnacbar(context);
        try {
          String uid = Provider.of<UserProv>(context, listen: false).currentUserDetails.id!;
          await FirebaseFirestore.instance.collection('auth').doc(uid).delete().then((value) async {
            await logOutUser().then((value) {
              Navigator.pop(context);
              Navigator.push(
                  context,
                  CupertinoPageRoute(
                      builder: (ctx) => const MySplashScreen(
                            screenTime: 100,
                          )));
            });
          });
        } catch (e) {
          Navigator.pop(context);
          showMyDialoge(
              context: context,
              content: Text(AppLocalizations.of(context)!.sensitiveOperation),
              no: '',
              yes: AppLocalizations.of(context)!.okay,
              onYes: () {
                Navigator.pop(context);
              });
          rethrow;
        }
      },
    );
  }

  Future<void> addReferralDetails(String userId, String referralCode, String referAmount) async {
    final fireStore = FirebaseFirestore.instance;

    try {
      final userDoc = await fireStore.collection('users').doc(userId).get();

      // Check if the user exists
      if (userDoc.exists) {
        final data = userDoc.data();
        if (data == null || !(data.containsKey('referralCode') && data.containsKey('referalAmount'))) {
          await fireStore.collection('users').doc(userId).set({
            if (!data!.containsKey('referralCode')) 'referralCode': referralCode,
            if (!data.containsKey('referalAmount')) 'referalAmount': referAmount,
          }, SetOptions(merge: true));
          log('Referral details added successfully for user: $userId');
        } else {
          log('Referral details already exist for user: $userId');
        }
      } else {
        log('User not found with ID: $userId');
      }
    } catch (e) {
      log('Failed to add referral details: $e');
    }
  }

  Future<void> fetchPolicies(context) async {
    await FirebaseFirestore.instance.collection('settings').doc('about').get().then((value) {
      aboutData = value.data() as Map;

      notifyListeners();
    });
  }
}
