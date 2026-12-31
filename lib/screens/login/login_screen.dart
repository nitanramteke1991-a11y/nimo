import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';
import 'package:nimo/providers/locals_provider.dart';
import 'package:nimo/staging/role_gate_screen.dart';
import 'package:provider/provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _loading = false;

  Future<void> _signInWithGoogle() async {
    if (_loading) return;
    setState(() => _loading = true);

    try {
      // Use the native Android Google Sign-In flow instead of a browser
      // Custom Tab. Firebase then validates the Google ID token.
      final googleUser = await GoogleSignIn(scopes: ['email']).signIn();
      if (googleUser == null) {
        return; // The user cancelled the account picker.
      }
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);

      if (userCredential.user == null || userCredential.user!.email == null) {
        throw FirebaseAuthException(
          code: 'missing-google-account',
          message: 'Google खात्याची माहिती मिळाली नाही.',
        );
      }

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const NimoRoleGateScreen(),
        ),
        (_) => false,
      );
    } on FirebaseAuthException catch (error) {
      debugPrint('NiMo Google/Firebase sign-in failed: ${error.code}');
      if (!mounted) return;
      final message = switch (error.code) {
        'account-exists-with-different-credential' =>
          'या ईमेलसाठी दुसरी लॉगिन पद्धत नोंदलेली आहे. मदतीसाठी Admin शी संपर्क करा.',
        'network-request-failed' =>
          'इंटरनेट कनेक्शन तपासा आणि पुन्हा प्रयत्न करा.',
        'operation-not-allowed' =>
          'Google लॉगिन सुरू केलेले नाही. कृपया Admin शी संपर्क करा.',
        'user-disabled' => 'हे खाते बंद केले आहे. Admin शी संपर्क करा.',
        'missing-google-account' => 'Google खात्याची माहिती मिळाली नाही.',
        _ => 'Google लॉगिन अयशस्वी झाले. पुन्हा प्रयत्न करा.',
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('लॉगिन करता आले नाही. कृपया पुन्हा प्रयत्न करा.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppLogo(height: 76),
                const SizedBox(height: 28),
                const Text(
                  'NiMo मध्ये प्रवेश करा',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: myBlack,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'तुमच्या Google खात्याने सुरक्षित लॉगिन करा. SMS OTP ची गरज नाही.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: Colors.black54),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : _signInWithGoogle,
                    icon: _loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.account_circle, size: 23),
                    label: Text(
                      _loading ? 'कृपया थांबा...' : 'Google ने लॉगिन करा',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: myPrimaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'प्रवेशाची परवानगी Admin कडून नियंत्रित केली जाते.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SizedBox(
        height: 40,
        child: Center(
          child: Consumer<LocalProvider>(
            builder: (context, local, child) {
              return Text('Version ~ ${local.appVersion ?? '1.0.0'}');
            },
          ),
        ),
      ),
    );
  }
}
