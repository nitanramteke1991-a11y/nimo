import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

Future<void> backgroundHandler(RemoteMessage message) async {
  debugPrint(
      "FCM background message helper called ..... \nmessage : ${message.toMap()}");
}

class FirebaseSMS {
  final _firebaseMessaging = FirebaseMessaging.instance;

  Future<void> initNotifications() async {
    await _firebaseMessaging.requestPermission();
    final fcmToken = await _firebaseMessaging.getToken();
    debugPrint('token : $fcmToken');
    FirebaseMessaging.onBackgroundMessage(backgroundHandler);
  }
}
