// In lib/services/notification_service.dart
import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:k144_app/admin/admin_screen.dart';
import 'package:k144_app/admin/group_detail_screen.dart';
import 'package:k144_app/firebase_options.dart';
import 'package:k144_app/screens/login_screen.dart';
import 'package:k144_app/screens/status_check_screen.dart';
import 'package:k144_app/utils/fade_page_route.dart';

import '../screens/welcome_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
NavigationAction? pendingNavigationAction;

class NavigationAction {
  final RemoteMessage message;
  NavigationAction({required this.message});
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  final AndroidNotificationChannel _channel = const AndroidNotificationChannel(
    'high_importance_channel', 'High Importance Notifications',
    description: 'This channel is used for important notifications.', importance: Importance.max,
  );

  Future<void> initialize() async {
    await FirebaseMessaging.instance.requestPermission();

    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) {
        // If the app was opened by a notification, handle it immediately
        handleNotificationTap(message);
      }
    });

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);
    const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('notification_icon');
    const InitializationSettings initializationSettings = InitializationSettings(android: initializationSettingsAndroid);
    await _flutterLocalNotificationsPlugin.initialize(initializationSettings);

    _handleForegroundMessages();
    _setupInteractedMessage();
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  }

  void handleNotificationTap(RemoteMessage message) {
    final screen = message.data['screen'] as String?;
    if (screen == null) return;

    final bool isLoggedIn = FirebaseAuth.instance.currentUser != null;

    if (!isLoggedIn) {
      // User is logged out.
      if (screen == 'status_check') {
        // This is a public screen, so navigate directly without login.
        final email = message.data['email'];
        if (email != null) {
          navigatorKey.currentState?.pushAndRemoveUntil(
            FadePageRoute(child: StatusCheckScreen(email: email)),
                (route) => false,
          );
        }
      } else {
        // This is a protected screen (like admin), so store the action and go to login.
        pendingNavigationAction = NavigationAction(message: message);
        navigatorKey.currentState?.pushAndRemoveUntil(
          FadePageRoute(child: const LoginScreen()),
              (route) => false,
        );
      }
      return;
    }

    // If the user is already logged in, navigate directly.
    switch (screen) {
      case 'status_check':
        final email = message.data['email'];
        if (email != null) navigatorKey.currentState?.push(FadePageRoute(child: StatusCheckScreen(email: email)));
        break;
      case 'group_detail':
        final groupId = message.data['groupId'];
        final newUserId = message.data['newUserId'];
        if (groupId != null) navigatorKey.currentState?.push(FadePageRoute(child: GroupDetailScreen(groupId: groupId, highlightedUserId: newUserId)));
        break;
      case 'admin_dashboard':
        navigatorKey.currentState?.push(FadePageRoute(child: const AdminScreen(initialTab: 'pending')));
        break;
    }
  }

  void _setupInteractedMessage() {
    FirebaseMessaging.onMessageOpenedApp.listen(handleNotificationTap);
  }

  void _handleForegroundMessages() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final String? action = message.data['action'];
      if (action == 'account_suspended' || action == 'account_deleted') {
        _showAccountStatusDialog(
          title: action == 'account_suspended' ? 'Account Suspended' : 'Account Deleted',
          content: action == 'account_suspended'
              ? 'Your account has been suspended by an administrator. You will be logged out.'
              : 'Your account has been permanently deleted by an administrator. You will be logged out.',
          adminEmail: message.data['adminEmail'] ?? '',
        );
        return;
      }

      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;
      if (notification != null && android != null) {
        _flutterLocalNotificationsPlugin.show(
          notification.hashCode,
          notification.title,
          notification.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              _channel.id, _channel.name,
              channelDescription: _channel.description, icon: 'notification_icon',
            ),
          ),
        );
      }
    });
  }

  void forceLogoutAndShowDialog({required String title, required String content, required String adminEmail}) {
    final context = navigatorKey.currentContext;
    if (context == null) return;
    final theme = Theme.of(context);
    FirebaseAuth.instance.signOut();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: AlertDialog(
            backgroundColor: Colors.white10,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Colors.white24)),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
            content: Column( /* ... your existing dialog content is correct ... */ ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: theme.primaryColor, foregroundColor: Colors.black),
                child: const Text("I Understand"),
                onPressed: () => Navigator.of(dialogContext).pushAndRemoveUntil(
                    FadePageRoute(child: const WelcomeScreen()), (route) => false),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAccountStatusDialog({required String title, required String content, required String adminEmail}) {
    final context = navigatorKey.currentContext;
    if (context == null) return;
    final theme = Theme.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return PopScope(
          canPop: false,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: AlertDialog(
              backgroundColor: Colors.white10,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Colors.white24)),
              title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(content, style: const TextStyle(color: Colors.white70)),
                  if (adminEmail.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text("For inquiries, please contact:", style: TextStyle(fontSize: 12, color: Colors.white54)),
                    SelectableText(adminEmail, style: TextStyle(color: theme.primaryColor)),
                  ]
                ],
              ),
              actions: <Widget>[
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primaryColor,
                    foregroundColor: Colors.black,
                  ),
                  child: const Text("I Understand"),
                  onPressed: () {
                    FirebaseAuth.instance.signOut();
                    Navigator.of(dialogContext).popUntil((route) => route.isFirst);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}