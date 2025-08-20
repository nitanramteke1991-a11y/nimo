import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';

import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:nimo/providers/auth_provider.dart';
import 'package:nimo/providers/locals_provider.dart';
import 'package:nimo/screens/login/ds_screen.dart';
import 'package:nimo/screens/splashscreen/splash_screen.dart';
import 'package:pinput/pinput.dart';
import 'package:provider/provider.dart';

class OTPverificationScreen extends StatefulWidget {
  const OTPverificationScreen({required this.phoneNO, super.key});

  final String phoneNO;

  @override
  State<OTPverificationScreen> createState() => _OTPverificationScreenState();
}

class _OTPverificationScreenState extends State<OTPverificationScreen> {
  bool loading = false;

  void verifyOTP(context, otp) async {
    loadingSnacbar(context);
    final authProv = Provider.of<UserAuth>(context, listen: false);
    try {
      await authProv.verifityOtp(otp, widget.phoneNO, context).then((value) {
        debugPrint('verified');
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (ctx) => const DisclaimerScreen()));
      });
    } catch (e) {
      print(e);
      mySnackBar(context, 'inavlid OTP');

      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SafeArea(
                child: AppLogo(
              height: 50,
            )),
            const SizedBox(
              height: 80,
            ),
            MyboldText(
              text: AppLocalizations.of(context)!.otpverification,
              size: 28,
            ),
            const SizedBox(
              height: 5,
            ),
            Text(
              AppLocalizations.of(context)!.codeSent,
              style: textDesSize15,
            ),
            const SizedBox(
              height: 5,
            ),
            Text(
              "+91 ${widget.phoneNO}",
              style: textDesSize15,
            ),
            const SizedBox(
              height: 40,
            ),
            Pinput(
              length: 6,
              defaultPinTheme: PinTheme(
                  height: 50,
                  width: 50,
                  textStyle: textstyle17,
                  decoration: BoxDecoration(
                      border: Border.all(color: myGrey),
                      borderRadius: BorderRadius.circular(5))),
              onCompleted: (value) {
                verifyOTP(context, value);
              },
            ),
            const SizedBox(
              height: 20,
            ),
            Consumer<UserAuth>(builder: (ctx, authProv, _) {
              return RichText(
                  text: TextSpan(
                      text: AppLocalizations.of(context)!.didntgetCode,
                      style: const TextStyle(color: myBlack, fontSize: 16),
                      children: [
                    if (authProv.maxTimerValue == 0)
                      TextSpan(
                          recognizer: TapGestureRecognizer()
                            ..onTap = () async {
                              await authProv.signin(
                                  context: context,
                                  isResendRequest: true,
                                  phone: widget.phoneNO);
                            },
                          text: " ${AppLocalizations.of(context)!.resendOTP}",
                          style: const TextStyle(color: myPrimaryColor)),
                    if (authProv.maxTimerValue > 0)
                      TextSpan(
                          recognizer: TapGestureRecognizer()
                            ..onTap = () {
                              authProv.startCountDown();
                            },
                          text: " Resend OTP in ${authProv.maxTimerValue} sec",
                          style: const TextStyle(color: myPrimaryColor))
                  ]));
            }),
            const SizedBox(
              height: 7,
            ),
            // RichText(
            //     text: TextSpan(
            //         text: AppLocalizations.of(context)!.tryautofill,
            //         style: textDesSize14,
            //         children: const [
            //       // TextSpan(
            //       //     text: AppLocalizations.of(context)!.signin,
            //       //     style: const TextStyle(color: myPrimaryColor))
            //     ]))
          ],
        ),
      ),
      bottomNavigationBar: Container(
        height: 40,
        alignment: Alignment.center,
        child: Consumer<LocalProvider>(
          builder: (context, local, child) {
            return Text("Version ~ ${local.appVersion ?? '1.0.0'}");
          },
        ),
      ),
    );
  }
}
