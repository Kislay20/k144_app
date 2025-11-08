// In lib/auth_gate.dart
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:k144_app/screens/home_screen.dart';
import 'package:k144_app/screens/verify_email_screen.dart';
import 'package:k144_app/screens/welcome_screen.dart';
import 'package:k144_app/services/notification_service.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<User?>? _userChangesSubscription;
  StreamSubscription<DocumentSnapshot>? _userStatusSubscription;

  @override
  void initState() {
    super.initState();
    // --- FIX: Assign the listener to the variable ---
    _userChangesSubscription = FirebaseAuth.instance.userChanges().listen((User? user) {
      _userStatusSubscription?.cancel(); // Cancel the old status listener
      if (user != null && user.emailVerified) {
        // If user is valid, start listening to their status in Firestore
        _listenToUserStatus(user.uid);
        // And handle any pending notification taps
        if (pendingNavigationAction != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            NotificationService().handleNotificationTap(pendingNavigationAction!.message);
            pendingNavigationAction = null;
          });
        }
      }
    });
  }

  void _listenToUserStatus(String uid) {
    _userStatusSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen((snapshot) {
      if (mounted && (!snapshot.exists || snapshot.data()?['status'] == 'suspended')) {
        NotificationService().forceLogoutAndShowDialog(
          title: !snapshot.exists ? 'Account Deleted' : 'Account Suspended',
          content: 'Your account has been modified by an administrator. You will be logged out.',
          adminEmail: "kislayjha844@gmail.com",
        );
      }
    });
  }

  @override
  void dispose() {
    // --- FIX: Cancel both subscriptions to prevent memory leaks ---
    _userChangesSubscription?.cancel();
    _userStatusSubscription?.cancel();
    super.dispose();
  }

  void _setupFCM(String uid) async {
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission();
    final fcmToken = await messaging.getToken();
    if (fcmToken != null) {
      // Save the token to the user's document
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'fcmToken': fcmToken,
      }, SetOptions(merge: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          final user = snapshot.data!;
          if (user.emailVerified) {
            _setupFCM(user.uid);
            return const HomeScreen();
          } else {
            return VerifyEmailScreen(email: user.email!);
          }
        } else {
          // FIX: This now correctly calls WelcomeScreen with no parameters.
          return const WelcomeScreen();
        }
      },
    );
  }
}