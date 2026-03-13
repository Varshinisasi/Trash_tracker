import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  /// Initialize notifications
  static Future<void> initialize() async {
    /// request permission (mobile + web)
    await _messaging.requestPermission();

    /// get device token
    final token = await _messaging.getToken();

    final user = FirebaseAuth.instance.currentUser;

    if (token != null && user != null) {
      await FirebaseFirestore.instance.collection("users").doc(user.uid).update(
        {"fcmToken": token},
      );
    }

    /// foreground notifications
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;

      if (notification != null) {
        _showLocalNotification(
          notification.title ?? "",
          notification.body ?? "",
        );
      }
    });
  }

  static Future<void> _showLocalNotification(String title, String body) async {
    const android = AndroidNotificationDetails(
      "complaint_channel",
      "Complaint Notifications",
      importance: Importance.max,
      priority: Priority.high,
    );

    const details = NotificationDetails(android: android);

    await _localNotifications.show(0, title, body, details);
  }
}
