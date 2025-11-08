// In lib/screens/signup_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:k144_app/utils/code_generator.dart';

class SignUpScreen extends StatefulWidget {
  final String inviteCode;
  final String? email; // Add this line
  const SignUpScreen({super.key, required this.inviteCode, this.email}); // Add it here too

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  // All your controllers and state variables are perfect, no changes needed here.
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  double _passwordStrength = 0;
  String _strengthText = "";

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_checkPasswordStrength);
  }

  @override
  void dispose() {
    _passwordController.removeListener(_checkPasswordStrength);
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _checkPasswordStrength() {
    String password = _passwordController.text.trim();
    if (password.isEmpty) {
      setState(() {
        _passwordStrength = 0;
        _strengthText = "";
      });
      return;
    }

    // A simple scoring system
    double score = 0;
    if (password.length >= 8) score += 0.25;
    if (RegExp(r'[A-Z]').hasMatch(password)) score += 0.25; // Contains uppercase
    if (RegExp(r'[0-9]').hasMatch(password)) score += 0.25; // Contains numbers
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password)) score += 0.25; // Contains special characters

    setState(() {
      _passwordStrength = score;
      if (score < 0.5) {
        _strengthText = "Weak";
      } else if (score < 0.75) {
        _strengthText = "Medium";
      } else if (score < 1.0) {
        _strengthText = "Good";
      } else {
        _strengthText = "Strong";
      }
    });
  }
  // In lib/screens/signup_screen.dart, inside the _SignUpScreenState class

  // In lib/screens/signup_screen.dart

  Widget _buildEmailField() {
    if (widget.email == null) {
      return TextField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        decoration: const InputDecoration(
          labelText: 'Email',
        ),
      );
    } else {
      return InputDecorator(
        decoration: InputDecoration(
          labelText: 'Email',
          labelStyle: const TextStyle(color: Colors.white70),
          // FIX: Replaced .withOpacity() with a predefined constant color
          fillColor: Colors.white10,
          filled: true,
          border: UnderlineInputBorder(
            // FIX: Replaced .withOpacity() with the new .withAlpha() method
            borderSide: BorderSide(color: Colors.white.withAlpha(26)), // ~10% opacity
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 8.0, bottom: 4.0),
          child: Text(
            widget.email!,
            style: const TextStyle(fontSize: 16, color: Colors.white),
          ),
        ),
      );
    }
  }

// --- REPLACE your existing _signUpUser function with this FINAL version ---
  Future<void> _signUpUser() async {
    // --- THIS IS THE FIX ---
    // If an email was passed to the widget, use that. Otherwise, use the controller.
    // This correctly handles both the pre-filled case and the manual entry case.
    final email = (widget.email ?? _emailController.text).trim();
    // --- END OF FIX ---

    final name = _nameController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    // Updated validation checks for clarity
    if (name.isEmpty || email.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please make sure all fields are filled out.")),
      );
      return;
    }
    if (password != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("The passwords you entered do not match.")),
      );
      return;
    }

    setState(() { _isLoading = true; });

    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final firestore = FirebaseFirestore.instance;

    try {
      final inviteDocRef = firestore.collection('inviteCodes').doc(widget.inviteCode);
      final inviteDoc = await inviteDocRef.get();

      if (!inviteDoc.exists) throw Exception("Invalid invite code.");
      final inviteData = inviteDoc.data()!;
      if (inviteData['isUsed'] == true) throw Exception("This invite code has already been used.");
      if (inviteData['email'] != null && inviteData['email'] != email) throw Exception("This invite code is not for you.");

      final userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: password);
      final user = userCredential.user;
      if (user == null) throw Exception("User creation failed.");

      await user.sendEmailVerification();

      final groupsQuery = firestore.collection('groups').where('memberCount', isLessThan: 12).limit(1);
      final groupSnapshot = await groupsQuery.get();

      await firestore.runTransaction((transaction) async {
        DocumentReference groupRef;
        if (groupSnapshot.docs.isNotEmpty) {
          groupRef = groupSnapshot.docs.first.reference;
          transaction.update(groupRef, {'members': FieldValue.arrayUnion([user.uid]), 'memberCount': FieldValue.increment(1)});
        } else {
          groupRef = firestore.collection('groups').doc();
          transaction.set(groupRef, {'members': [user.uid], 'memberCount': 1, 'createdAt': FieldValue.serverTimestamp()});
        }

        final userRef = firestore.collection('users').doc(user.uid);
        transaction.set(userRef, {
          'name': name, 'email': email, 'uid': user.uid, 'role': 'member',
          'status': 'active', 'groupId': groupRef.id,
          'createdAt': FieldValue.serverTimestamp(), 'lastActive': FieldValue.serverTimestamp(),
          'fcmToken': await FirebaseMessaging.instance.getToken()
        });

        transaction.update(inviteDocRef, {'isUsed': true});
      });

      for (int i = 0; i < 2; i++) {
        final newCode = await generateUniqueInviteCode(firestore);
        await firestore.collection('inviteCodes').doc(newCode).set({
          'code': newCode,
          'email': null,
          'isUsed': false,
          'generatedBy': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      if (navigator.mounted) {
        navigator.popUntil((route) => route.isFirst);
      }

    } catch (e) {
      scaffoldMessenger.showSnackBar(SnackBar(content: Text(e.toString().replaceAll("Exception: ", ""))));
    } finally {
      if (mounted) { setState(() { _isLoading = false; }); }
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
              gradient: LinearGradient(colors: [Color(0xFF000000), Color(0xFF1A237E)], begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0.3, 1.0]),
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
                    const SizedBox(height: 20),
                    const Text('Join the Circle', textAlign: TextAlign.center, style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Text('Using Invite Code: ${widget.inviteCode}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 40),
                    TextField(controller: _nameController, decoration: const InputDecoration(labelText: 'Name')),
                    const SizedBox(height: 20),
                    // Find the email TextField
                    // In lib/screens/signup_screen.dart

                    // NEW CODE
                    _buildEmailField(),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _passwordController,
                      obscureText: !_isPasswordVisible,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        suffixIcon: IconButton(
                          icon: Icon(_isPasswordVisible ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() { _isPasswordVisible = !_isPasswordVisible; }),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // --- NEW: The strength indicator UI ---
                    if (_passwordController.text.isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LinearProgressIndicator(
                            value: _passwordStrength,
                            backgroundColor: Colors.grey[700],
                            color: _passwordStrength <= 0.25 ? Colors.red : (_passwordStrength <= 0.5 ? Colors.orange : (_passwordStrength <= 0.75 ? Colors.blue : Colors.green)),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _strengthText,
                            style: TextStyle(
                              color: _passwordStrength <= 0.25 ? Colors.red : (_passwordStrength <= 0.5 ? Colors.orange : (_passwordStrength <= 0.75 ? Colors.blue : Colors.green)),
                            ),
                          ),
                        ],
                      ),
                    // --- END: The strength indicator UI ---

                    const SizedBox(height: 20),
                    TextField(
                      controller: _confirmPasswordController,
                      obscureText: !_isConfirmPasswordVisible,
                      decoration: InputDecoration(
                        labelText: 'Confirm Password',
                        suffixIcon: IconButton(
                          icon: Icon(_isConfirmPasswordVisible ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() { _isConfirmPasswordVisible = !_isConfirmPasswordVisible; }),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _signUpUser,
                      child: _isLoading
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.black))
                          : const Text('SIGN UP'),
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