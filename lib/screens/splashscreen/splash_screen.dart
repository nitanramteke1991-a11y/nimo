import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:nimo/botton_nav_bar.dart';
import 'package:nimo/providers/locals_provider.dart';
import 'package:nimo/screens/languages/languages_screen.dart';
import 'package:nimo/screens/login/login_screen.dart';
import 'package:nimo/staging/role_gate_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MySplashScreen extends StatefulWidget {
  const MySplashScreen({this.screenTime = 0, super.key});

  // Optional branding hold for previews; production navigation is not delayed.
  final int screenTime;

  @override
  State<MySplashScreen> createState() => _MySplashScreenState();
}

class _MySplashScreenState extends State<MySplashScreen> {
  Future<void> checkLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final isLogin = FirebaseAuth.instance.currentUser != null;

    if (prefs.containsKey('lang')) {
      final localProv = Provider.of<LocalProvider>(context, listen: false);
      localProv.setLocal(Locale(prefs.getString('lang')!));
    }

    if (widget.screenTime > 0) {
      await Future.delayed(Duration(milliseconds: widget.screenTime));
    }
    if (!mounted) return;

    if (!prefs.containsKey('lang')) {
      Navigator.pushAndRemoveUntil(
        context,
        CupertinoPageRoute(builder: (ctx) => const ChooseLanguageScreen()),
        (route) => false,
      );
    } else if (isLogin) {
      Navigator.pushAndRemoveUntil(
        context,
        CupertinoPageRoute(builder: (ctx) => const NimoRoleGateScreen()),
        (route) => false,
      );
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        CupertinoPageRoute(builder: (ctx) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  void initState() {
    super.initState();
    checkLogin();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 130,
              width: 130,
              child: Image.asset('assets/icons/nimo.jpg'),
            ),
            const SizedBox(width: 7),
            const Text(
              'NIMO',
              style: TextStyle(
                fontFamily: 'Kodchasan',
                fontSize: 40,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
