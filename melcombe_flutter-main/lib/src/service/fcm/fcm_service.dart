import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FCMService {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  // Get permission for notifications (required for iOS)
  Future<bool> requestPermission() async {
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    if (kDebugMode) {
      print('User granted permission: ${settings.authorizationStatus}');
    }

    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  // Get the FCM token
  Future<String?> getToken() async {
    try {
      String? token = await _firebaseMessaging.getToken();
      if (kDebugMode) {
        print('FCM Token: $token');
      }
      return token;
    } catch (e) {
      if (kDebugMode) {
        print('Failed to get FCM token: $e');
      }
      return null;
    }
  }

  Future<String?> getApnsToken() async {
    try {
      String? apnsToken = await _firebaseMessaging.getAPNSToken();
      if (kDebugMode) {
        print('APNs Token: $apnsToken');
      }
      return apnsToken;
    } catch (e) {
      if (kDebugMode) {
        print('Failed to get APNs token: $e');
      }
      return null;
    }
  }

  // Configure foreground message handling
  void configureMessageHandling() {
    // Handle messages when the app is in the foreground
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (kDebugMode) {
        print('Got a message whilst in the foreground!');
        print('Message data: ${message.data}');

        if (message.notification != null) {
          print(
            'Message also contained a notification: ${message.notification}',
          );
        }
      }

      // Here you can add custom foreground notification handling
      // For example, show a custom in-app notification
    });
  }

  // Setup message listeners for when the app is opened from terminated state
  Future<void> setupInitialMessageHandling() async {
    // Get any messages which caused the application to open from terminated state
    RemoteMessage? initialMessage =
        await _firebaseMessaging.getInitialMessage();

    if (initialMessage != null) {
      if (kDebugMode) {
        print(
          'App opened from terminated state with message: ${initialMessage.data}',
        );
      }
      // Handle the initial message - e.g., navigate to a specific screen
      _handleMessage(initialMessage);
    }

    // Handle message when app is in background but not terminated
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessage);
  }

  // Handle the message, e.g., navigate to a specific screen
  void _handleMessage(RemoteMessage message) {
    if (kDebugMode) {
      print('Handling message with data: ${message.data}');
    }

    // Parse the message data and decide what action to take
    // For example, navigate to a specific screen based on the message
    // You can add navigation logic here
  }
}

// Provider for FCM service
final fcmServiceProvider = Provider<FCMService>((ref) => FCMService());
