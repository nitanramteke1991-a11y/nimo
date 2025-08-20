import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:nimo/botton_nav_bar.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/dynamicLink.dart';
import 'package:nimo/providers/locals_provider.dart';
import 'package:nimo/screens/languages/languages_screen.dart';
import 'package:nimo/screens/login/login_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:translator/translator.dart';

class MySplashScreen extends StatefulWidget {
  const MySplashScreen({this.screenTime = 3000, super.key});

  final int screenTime;

  @override
  State<MySplashScreen> createState() => _MySplashScreenState();
}

class _MySplashScreenState extends State<MySplashScreen> {
  bool isLogin = false;
  String? auth;
  void checkLogin() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      auth = FirebaseAuth.instance.currentUser!.uid;
      debugPrint("isAthenticated : true");
    } catch (e) {
      debugPrint("isAthenticated : false");
    } //https://nimo.page.link/jyX9AUpizGjX52Qz8
    if (auth == null) {
      prefs.setBool('islogin', false);
      setState(() {
        isLogin = prefs.getBool('islogin')!;
        // authInstence.updateLoginInfo();
      });
    } else {
      prefs.setBool('islogin', true);
      setState(() {
        isLogin = prefs.getBool('islogin')!;
        // authInstence.updateLoginInfo();
      });
    }

    if (prefs.containsKey('lang')) {
      final localProv = Provider.of<LocalProvider>(context, listen: false);

      localProv.setLocal(Locale(prefs.getString('lang')!));
    }

    // prefs.remove('lang');
    // DynamicLinkProvider().initInitialLink();
    await Future.delayed(Duration(milliseconds: widget.screenTime), () {
      if (!prefs.containsKey('lang')) {
        Navigator.pushAndRemoveUntil(
          context,
          CupertinoPageRoute(builder: (ctx) => const ChooseLanguageScreen()),
          (route) => false,
        );
      } else if (isLogin) {
        Navigator.pushAndRemoveUntil(
          context,
          CupertinoPageRoute(builder: (ctx) => const BottomNavBar()),
          (route) => false,
        );
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          CupertinoPageRoute(builder: (ctx) => const LoginScreen()),
          (route) => false,
        );
      }
    });
  }

  @override
  void initState() {
    checkLogin();
    super.initState();
  }

  List languagecodes = [
    "hi",
    "bn",
    "ta",
  ];

  void printsforDiffrentLanguage() {
    for (var item in languagecodes) {
      GoogleTranslator()
          .translate('hello i am gourav', from: 'en', to: item)
          .then((value) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    // printsforDiffrentLanguage();
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
                height: 130,
                width: 130,
                child: Image.asset('assets/icons/nimo.jpg')),
            const SizedBox(
              width: 7,
            ),
            const Text(
              'NIMO',
              style: TextStyle(
                  fontFamily: 'Kodchasan',
                  fontSize: 40,
                  fontWeight: FontWeight.bold),
            )
          ],
        ),
      ),
    );
  }
}
