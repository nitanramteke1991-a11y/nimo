import 'dart:developer' as d;
import 'dart:math';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:nimo/constant/messaging.dart';
import 'package:nimo/firebase_options.dart';
import 'package:nimo/l10n/l10n.dart';
import 'package:nimo/providers/application_provider.dart';
import 'package:nimo/providers/auth_provider.dart';
import 'package:nimo/providers/banner_provider.dart';
import 'package:nimo/providers/category_provider.dart';
import 'package:nimo/providers/locals_provider.dart';
import 'package:nimo/providers/service_provider.dart';
import 'package:nimo/providers/user_provider.dart';
import 'package:nimo/screens/splashscreen/splash_screen.dart';
import 'package:provider/provider.dart';

String generateReferralCode() {
  final random = Random();
  final code = random.nextInt(900000) + 100000;
  return 'REF$code';
}

String? token;

// Define a global key for navigation from notifications
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// Then in your main() function, make sure to register the handler properly:

void main() async {
  WidgetsFlutterBinding
      .ensureInitialized(); // Fix this line, it should be ensureInitialized()

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Initialize notifications first
  await ReminderNotification.init();

  // Then initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Register background handler
  FirebaseMessaging.onBackgroundMessage(backgroundHandler);

  // Set up subscription and listeners
  await FirebaseMessaging.instance.subscribeToTopic('all');
  token = await FirebaseMessaging.instance.getToken();
  d.log("FCM Token: $token");

  if (token != null) {
    await FirebaseMessaging.instance.subscribeToTopic(
      RegExp(r'^[a-zA-Z0-9-_.~%]{1,900}$').hasMatch("$token")
          ? token!
          : "default",
    );
  }

  // Set up foreground message handling
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    d.log("Foreground message received: ${message.data}");
    ReminderNotification.createNotification(
      title: message.data["title"] ?? "New Notification",
      body: message.data["body"] ?? "",
      imageUrl: message.data["image"],
    );
  });

  // Handle app opened from background via notification
  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    d.log('App opened from background via notification: ${message.data}');
    // Handle navigation or other actions here
  });

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (ctx) => LocalProvider()),
        ChangeNotifierProvider(create: (ctx) => UserAuth()),
        ChangeNotifierProvider(create: (ctx) => Categories()),
        ChangeNotifierProvider(create: (ctx) => Services()),
        ChangeNotifierProvider(create: (ctx) => Banners()),
        ChangeNotifierProvider(create: (ctx) => UserProv()),
        ChangeNotifierProvider(create: (ctx) => Applications())
      ],
      child: Builder(
        builder: (context) {
          final locale = Provider.of<LocalProvider>(context).locale;
          return MaterialApp(
            navigatorKey:
                navigatorKey, // Add navigator key for notification navigation
            debugShowCheckedModeBanner: false,
            title: 'NIMO',
            locale: locale,
            supportedLocales: L10n.all,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            theme: ThemeData(
              scaffoldBackgroundColor: Colors.white,
              primarySwatch: Colors.blue,
            ),
            home: const MySplashScreen(),
          );
        },
      ),
    );
  }
}
