import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:k144_app/screens/signup_screen.dart';
import 'package:k144_app/utils/fade_page_route.dart';

class EnterCodeScreen extends StatefulWidget {
  const EnterCodeScreen({super.key});

  @override
  State<EnterCodeScreen> createState() => _EnterCodeScreenState();
}

class _EnterCodeScreenState extends State<EnterCodeScreen> {
  final _codeController = TextEditingController();
  bool _isLoading = false;

  // In lib/screens/enter_code_screen.dart

  void _checkInviteCode() async {
    final code = _codeController.text.trim().toUpperCase();
    if (code.isEmpty) {
      return;
    }

    setState(() { _isLoading = true; });

    // Capture context-sensitive variables before async gaps
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      final query = await FirebaseFirestore.instance
          .collection('inviteCodes')
          .where('code', isEqualTo: code)
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        throw Exception('Invalid invite code.');
      }

      final doc = query.docs.first;
      final data = doc.data();
      final isUsed = data['isUsed'] as bool;

      if (isUsed) {
        throw Exception('This code has already been used.');
      }

      // --- THIS IS THE FIX ---
      // Get the email from the document (it might be null if it's a general code)
      final String? email = data['email'];

      if (navigator.mounted) {
        // Pass both the code and the (possibly null) email to the next screen
        navigator.push(
          FadePageRoute(child: SignUpScreen(inviteCode: code, email: email)),
        );
      }
      // --- END OF FIX ---

    } catch (e) {
      if (scaffoldMessenger.mounted) {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst("Exception: ", "")),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(),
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
          Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(25.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Image.asset(
                      'assets/images/logo.png',
                      height: 120, // Adjust the size as you see fit
                    ),
                    const SizedBox(height: 30),
                    const Text(
                      'Enter Your Code',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 50),
                    TextField(
                      controller: _codeController,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 24, letterSpacing: 3),
                      autocorrect: false,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        hintText: 'ABC-123',
                        hintStyle: TextStyle(color: Colors.white30, letterSpacing: 3),
                      ),
                    ),
                    const SizedBox(height: 40),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _checkInviteCode,
                      child: _isLoading
                          ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 3, color: Colors.black),
                      )
                          : const Text('SUBMIT'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}