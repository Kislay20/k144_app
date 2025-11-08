// In lib/screens/welcome_screen.dart
import 'package:flutter/material.dart';
import 'package:k144_app/screens/apply_screen.dart';
import 'package:k144_app/screens/enter_code_screen.dart';
import 'package:k144_app/screens/login_screen.dart';
import 'package:k144_app/screens/status_check_screen.dart';
import 'package:k144_app/utils/fade_page_route.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF000000), Color(0xFF1A237E)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.3, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(25.0),
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Image.asset('assets/images/logo.png', width: 120, height: 120),
                          const SizedBox(height: 10),
                          const Text(
                            'A community for global transformation.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16, color: Colors.white70),
                          ),
                          const SizedBox(height: 70),
                          ElevatedButton(
                            onPressed: () => Navigator.push(context, FadePageRoute(child: const EnterCodeScreen())),
                            child: const Text('ENTER THE CIRCLE'),
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton(
                            onPressed: () => Navigator.push(context, FadePageRoute(child: const ApplyScreen())),
                            child: const Text('REQUEST ACCESS'),
                          ),
                          const SizedBox(height: 20),
                          TextButton(
                            onPressed: () => Navigator.push(context, FadePageRoute(child: const LoginScreen())),
                            child: const Text(
                              'Already a member? Log In',
                              style: TextStyle(color: Color(0xFFD4AF37)),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.push(context, FadePageRoute(child: const StatusCheckScreen())),
                            child: const Text('Check Application Status', style: TextStyle(color: Colors.white70)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}