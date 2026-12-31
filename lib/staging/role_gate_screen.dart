import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/material.dart';
import 'package:nimo/staging/nimo_staging_api.dart';
import 'package:nimo/staging/staging_dashboard.dart';
import 'package:nimo/staging/customer_dashboard.dart';
import 'package:nimo/screens/login/login_screen.dart';

class NimoRoleGateScreen extends StatefulWidget {
  const NimoRoleGateScreen({super.key});

  @override
  State<NimoRoleGateScreen> createState() => _NimoRoleGateScreenState();
}

class _NimoRoleGateScreenState extends State<NimoRoleGateScreen> {
  late Future<Set<String>> _rolesFuture;
  final NimoStagingApi _api = NimoStagingApi();

  bool get _configurationValid =>
      nimoExpectedRole == 'admin' || nimoExpectedRole == 'manager_operator' || nimoExpectedRole == 'customer';

  @override
  void initState() {
    super.initState();
    _rolesFuture = _api.getMyRoles();
  }

  bool _hasExpectedRole(Set<String> roles) {
    if (nimoExpectedRole == 'admin') {
      return roles.contains('admin') || roles.contains('super_admin');
    }
    if (nimoExpectedRole == 'manager_operator') return roles.contains('manager_operator');
    return nimoExpectedRole == 'customer' && roles.contains('customer');
  }

  Future<void> _signOut() async {
    await GoogleSignIn().signOut();
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  void _retry() {
    setState(() => _rolesFuture = _api.getMyRoles());
  }

  @override
  Widget build(BuildContext context) {
    if (!_configurationValid) {
      return _messagePage(
        title: 'अॅप सेटिंग अपूर्ण',
        message: 'या APK साठी अधिकृत भूमिका निश्चित केलेली नाही. प्रवेश बंद केला आहे.',
        actionLabel: 'लॉगआउट',
        onAction: _signOut,
      );
    }

    return FutureBuilder<Set<String>>(
      future: _rolesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          final error = snapshot.error;
          return _messagePage(
            title: 'खाते तपासणी पूर्ण झाली नाही',
            message: error is NimoApiException
                ? error.message
                : 'सर्व्हरशी संपर्क झाला नाही. पुन्हा प्रयत्न करा.',
            actionLabel: 'पुन्हा प्रयत्न करा',
            onAction: _retry,
            secondaryLabel: 'लॉगआउट',
            onSecondary: _signOut,
          );
        }
        final roles = snapshot.data ?? <String>{};
        if (!_hasExpectedRole(roles)) {
          return _messagePage(
            title: 'प्रवेश नाकारला',
            message: nimoExpectedRole == 'admin'
                ? 'या खात्याला Admin परवानगी नाही.'
                : nimoExpectedRole == 'customer'
                    ? 'या खात्याला Customer प्रवेश उपलब्ध नाही.'
                    : 'या खात्याला Manager/Operator परवानगी नाही.',
            actionLabel: 'लॉगआउट',
            onAction: _signOut,
          );
        }
        if (nimoExpectedRole == 'customer') return CustomerDashboard(api: _api);
        return StagingDashboard(role: nimoExpectedRole, api: _api);
      },
    );
  }

  Widget _messagePage({
    required String title,
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
    String? secondaryLabel,
    VoidCallback? onSecondary,
  }) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.security, size: 54, color: Colors.pink),
              const SizedBox(height: 16),
              Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(onPressed: onAction, child: Text(actionLabel)),
              ),
              if (secondaryLabel != null && onSecondary != null)
                TextButton(onPressed: onSecondary, child: Text(secondaryLabel)),
            ],
          ),
        ),
      ),
    );
  }
}
