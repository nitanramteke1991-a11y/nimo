import 'dart:developer';
import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class ReminderNotification {
  static const String channelKey = 'default_channel';

  // Initialize notifications
  static Future<void> init() async {
    await AwesomeNotifications().initialize(
      null, // No default icon needed when using FCM
      [
        NotificationChannel(
          channelKey: channelKey,
          channelName: 'Default notifications',
          channelDescription: 'All app notifications',
          playSound: true,
          channelShowBadge: true,
          enableVibration: true,
          importance: NotificationImportance.High,
          defaultRingtoneType: DefaultRingtoneType.Notification,
        ),
      ],
      debug: true,
    );

    // Request notification permissions
    await AwesomeNotifications().isNotificationAllowed().then((isAllowed) {
      if (!isAllowed) {
        AwesomeNotifications().requestPermissionToSendNotifications();
      }
    });
  }

  // Create and display a notification
  static Future<void> createNotification({
    required String title,
    required String body,
    String? imageUrl,
  }) async {
    final id = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    await AwesomeNotifications().createNotification(
      content: NotificationContent(
        id: id,
        channelKey: channelKey,
        title: title,
        body: body,
        notificationLayout: imageUrl != null
            ? NotificationLayout.BigPicture
            : NotificationLayout.Default,
        bigPicture: imageUrl,
        displayOnBackground: true,
        displayOnForeground: true,
      ),
    );
    log('Notification created with title: $title, body: $body');
  }
}

// Then update your main.dart file with this backgroundHandler function

@pragma('vm:entry-point')
Future<void> backgroundHandler(RemoteMessage message) async {
  // This is critical for terminated state - must initialize Firebase first
  await Firebase.initializeApp();

  log("Background message received: ${message.data}");

  // Initialize notification system
  await ReminderNotification.init();

  // Create notification from the message data
  await ReminderNotification.createNotification(
    title: message.data["title"] ?? "New Notification",
    body: message.data["body"] ?? "",
    imageUrl: message.data["image"],
  );
}
