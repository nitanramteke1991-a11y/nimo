import 'dart:developer';
import 'dart:ffi';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/auth_provider.dart';
import 'package:nimo/providers/locals_provider.dart';
import 'package:nimo/screens/policies/about_us_screen.dart';
import 'package:nimo/widgets/submit_button.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  late Animation<Offset> _slideleftAnimation;
  late Animation<Offset> _sliderightAnimation;

  final TextEditingController _phoneNoController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _referalController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _pincodeController = TextEditingController();
  final TextEditingController _districtController = TextEditingController();

  final _form = GlobalKey<FormState>();

  bool wantToLogin = true;
  bool loading = false;
  bool _termsAccepted = false;

  void login(context) async {
    // loadingSnacbar(context);
    if (_form.currentState!.validate()) {
      final authProv = Provider.of<UserAuth>(context, listen: false);
      authProv.updateLoginDetails(
          name: _nameController.text, email: _emailController.text);
      await authProv
          .signin(context: context, phone: _phoneNoController.text)
          .then((value) {});
    }
  }

  Future<void> onLogin(context) async {
    final auth = Provider.of<UserAuth>(context, listen: false);

    if (_form.currentState!.validate()) {
      setState(() {
        loading = true;
      });
      bool isnew = await auth.isNewUser('+91${_phoneNoController.text}');

      if (isnew) {
        setState(() {
          loading = false;
        });
        showMyDialoge(
            context: context,
            content: Text(AppLocalizations.of(context)!.noAccountFound),
            no: AppLocalizations.of(context)!.okay,
            yes: AppLocalizations.of(context)!.creatAccount,
            onYes: () {
              Navigator.pop(context);
              _animationController.reset();
              _animationController.forward();
              _phoneNoController.clear();
              setState(() {
                wantToLogin = false;
              });
            });
      } else {
        setState(() {
          loading = false;
        });
        // auth.updateIUserName(_nameController.text, _emailController.text);
        await auth.signin(context: context, phone: _phoneNoController.text);
      }
    }
  }

  Future<void> onCreateAccount(context) async {
    if (!_termsAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please accept the terms and conditions"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final auth = Provider.of<UserAuth>(context, listen: false);

    if (_form.currentState!.validate()) {
      setState(() {
        loading = true;
      });
      bool isnew = await auth.isNewUser('+91${_phoneNoController.text}');
      log("message me is new user $isnew");
      if (!isnew) {
        setState(() {
          loading = false;
        });
        showMyDialoge(
            context: context,
            content: Text(AppLocalizations.of(context)!
                .accountExist("+91${_phoneNoController.text}")),
            no: AppLocalizations.of(context)!.okay,
            yes: AppLocalizations.of(context)!.login,
            onYes: () {
              Navigator.pop(context);
              _animationController.reset();
              _animationController.forward();
              _emailController.clear();
              _nameController.clear();
              _phoneNoController.clear();
              _referalController.clear();
              setState(() {
                wantToLogin = true;
              });
            });
      } else {
        log("message me else you are not logged in");
        setState(() {
          loading = false;
        });

        auth.updateLoginDetails(
          name: _nameController.text,
          email: _emailController.text,
          pincode: _pincodeController.text,
          district: _districtController.text,
          referalCode: _referalController.text,
        );

        await auth.signin(context: context, phone: _phoneNoController.text);
      }
    }
  }

  @override
  void initState() {
    _animationController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300))
      ..forward();

    _slideleftAnimation = Tween<Offset>(
            begin: const Offset(2.0, 0.0), end: const Offset(0.0, 0.0))
        .animate(_animationController);
    _sliderightAnimation = Tween<Offset>(
            begin: const Offset(-2.0, 0.0), end: const Offset(0.0, 0.0))
        .animate(_animationController);

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
        width: double.infinity,
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SafeArea(
                  child: AppLogo(
                height: 50,
              )),
              const SizedBox(
                height: 80,
              ),
              SlideTransition(
                position:
                    wantToLogin ? _sliderightAnimation : _slideleftAnimation,
                child: Container(
                  child: wantToLogin ? loginForm(context) : signUpForm(context),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        height: 40,
        alignment: Alignment.center,
        child: Consumer<LocalProvider>(
          builder: (context, local, child) {
            return Text("Version ~ ${local.appVersion ?? '1.0.4'}");
          },
        ),
      ),
    );
  }

  Padding loginForm(BuildContext context) {
    return Padding(
      padding: EdgeInsets.zero,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            MyboldText(
              text: AppLocalizations.of(context)!.login,
              size: 28,
            ),
            const SizedBox(
              height: 5,
            ),
            Text(
              AppLocalizations.of(context)!.enterphoneNo,
              style: textDesSize15,
            ),
            const SizedBox(
              height: 50,
            ),
            TextFormField(
              controller: _phoneNoController,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                prefixIcon: Container(
                  width: 70,
                  padding: const EdgeInsets.only(bottom: 2.5),
                  alignment: Alignment.center,
                  child: Text(
                    '+91',
                    style: textstyle17,
                  ),
                ),
                hintText: AppLocalizations.of(context)!.enterphoneNo,
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value!.isEmpty) {
                  return AppLocalizations.of(context)!
                      .pleaseEnter(AppLocalizations.of(context)!.phoneNumber);
                } else if (value.length < 10) {
                  return AppLocalizations.of(context)!.pleaseEnter(
                      "${AppLocalizations.of(context)!.valid.toLowerCase()} ${AppLocalizations.of(context)!.phoneNumber.toLowerCase()}.");
                } else {
                  return null;
                }
              },
            ),
            const SizedBox(
              height: 30,
            ),
            SubmitButton(
                onTap: () async {
                  await onLogin(context);
                },
                loading: loading,
                lable: AppLocalizations.of(context)!.genrateOTP),
            const SizedBox(
              height: 20,
            ),
            RichText(
                text: TextSpan(
                    text: AppLocalizations.of(context)!.donthaveAcc,
                    style: const TextStyle(color: myBlack, fontSize: 15),
                    children: [
                  TextSpan(
                      recognizer: TapGestureRecognizer()
                        ..onTap = () {
                          _phoneNoController.clear();
                          setState(() {
                            wantToLogin = false;
                          });
                          _animationController.reset();
                          _animationController.forward();
                        },
                      text: AppLocalizations.of(context)!.signin,
                      style: const TextStyle(color: myPrimaryColor))
                ])),
          ],
        ),
      ),
    );
  }

  Padding signUpForm(BuildContext context) {
    return Padding(
      padding: EdgeInsets.zero,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            MyboldText(
              text: AppLocalizations.of(context)!.signup,
              size: 28,
            ),
            const SizedBox(
              height: 5,
            ),
            Text(
              AppLocalizations.of(context)!.enteryourDetails,
              style: textDesSize15,
            ),
            const SizedBox(
              height: 50,
            ),
            TextFormField(
              controller: _nameController,
              keyboardType: TextInputType.name,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                prefixIcon:
                    const SizedBox(width: 70, child: Icon(Icons.person)),
                hintText: AppLocalizations.of(context)!.enterName,
              ),
              validator: (value) {
                if (value!.isEmpty) {
                  return AppLocalizations.of(context)!
                      .pleaseEnter(AppLocalizations.of(context)!.name);
                } else {
                  return null;
                }
              },
            ),
            const SizedBox(
              height: 10,
            ),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                prefixIcon: const SizedBox(width: 70, child: Icon(Icons.email)),
                hintText: AppLocalizations.of(context)!.enteremailAddress,
              ),
              validator: (value) {
                String pattern =
                    r'^[\w-]+(\.[\w-]+)*@([a-zA-Z0-9-]+\.)+[a-zA-Z]{2,7}$';
                final regex = RegExp(pattern);
                if (value!.trim().isEmpty) {
                  return AppLocalizations.of(context)!.pleaseEnter(
                      AppLocalizations.of(context)!.emailAddress.toLowerCase());
                } else if (!regex.hasMatch(value.trim())) {
                  return AppLocalizations.of(context)!.pleaseEnter(
                      "${AppLocalizations.of(context)!.valid.toLowerCase()} ${AppLocalizations.of(context)!.emailAddress.toLowerCase()}.");
                } else {
                  return null;
                }
              },
            ),
            const SizedBox(
              height: 10,
            ),
            TextFormField(
              controller: _pincodeController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                prefixIcon:
                    const SizedBox(width: 70, child: Icon(Icons.person)),
                hintText: AppLocalizations.of(context)!.pincode,
              ),
              validator: (value) {
                if (value!.isEmpty) {
                  return AppLocalizations.of(context)!.pleaseEnter(
                      AppLocalizations.of(context)!.pincode.toLowerCase());
                } else {
                  return null;
                }
              },
            ),
            const SizedBox(
              height: 10,
            ),
            TextFormField(
              controller: _districtController,
              keyboardType: TextInputType.name,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                prefixIcon:
                    const SizedBox(width: 70, child: Icon(Icons.person)),
                hintText: AppLocalizations.of(context)!.district,
              ),
              validator: (value) {
                if (value!.isEmpty) {
                  return AppLocalizations.of(context)!.pleaseEnter(
                      AppLocalizations.of(context)!.district.toLowerCase());
                } else {
                  return null;
                }
              },
            ),
            const SizedBox(
              height: 10,
            ),
            TextFormField(
              controller: _phoneNoController,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                prefixIcon: Container(
                  width: 70,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.only(bottom: 2.5),
                  child: Text(
                    '+91',
                    style: textstyle17,
                  ),
                ),
                hintText: AppLocalizations.of(context)!.enterphoneNo,
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value!.isEmpty) {
                  return AppLocalizations.of(context)!.pleaseEnter(
                      "${AppLocalizations.of(context)!.phoneNumber}.");
                } else if (value.length < 10) {
                  return AppLocalizations.of(context)!.pleaseEnter(
                      "${AppLocalizations.of(context)!.valid.toLowerCase()} ${AppLocalizations.of(context)!.phoneNumber}");
                } else {
                  return null;
                }
              },
            ),
            const SizedBox(
              height: 10,
            ),
            TextFormField(
              controller: _referalController,
              keyboardType: TextInputType.name,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                prefixIcon:
                    const SizedBox(width: 70, child: Icon(Icons.people)),
                hintText: "referal Code",
              ),
            ),
            const SizedBox(
              height: 20,
            ),
            Row(
              children: [
                Checkbox(
                  value: _termsAccepted,
                  onChanged: (value) {
                    setState(() {
                      _termsAccepted = value!;
                    });
                  },
                  activeColor: myPrimaryColor,
                ),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      text: "I accept the ",
                      style: const TextStyle(color: myBlack, fontSize: 14),
                      children: [
                        TextSpan(
                          text: "Terms and Conditions",
                          style: const TextStyle(
                            color: myPrimaryColor,
                            fontWeight: FontWeight.bold,
                            decoration: TextDecoration.underline,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const termsAndCondtionScreen(),
                                ),
                              );
                            },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(
              height: 20,
            ),
            SubmitButton(
                onTap: () async {
                  await onCreateAccount(context);
                },
                loading: loading,
                lable: AppLocalizations.of(context)!.genrateOTP),
            const SizedBox(
              height: 20,
            ),
            RichText(
                text: TextSpan(
                    text:
                        "${AppLocalizations.of(context)!.alreadyHaveAccount} ",
                    style: const TextStyle(color: myBlack, fontSize: 15),
                    children: [
                  TextSpan(
                    recognizer: TapGestureRecognizer()
                      ..onTap = () {
                        _emailController.clear();
                        _nameController.clear();
                        _phoneNoController.clear();
                        setState(() {
                          wantToLogin = true;
                          _termsAccepted = false;
                        });

                        _animationController.reset();
                        _animationController.forward();
                      },
                    text: AppLocalizations.of(context)!.login,
                    style: const TextStyle(
                      color: myPrimaryColor,
                    ),
                  )
                ])),
          ],
        ),
      ),
    );
  }
}
