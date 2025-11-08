import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class ApplyScreen extends StatefulWidget {
  const ApplyScreen({super.key});

  @override
  State<ApplyScreen> createState() => _ApplyScreenState();
}

class _ApplyScreenState extends State<ApplyScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _giftController = TextEditingController();
  bool _isLoading = false;

  void _submitApplication() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final gift = _giftController.text.trim();

    if (name.isEmpty || email.isEmpty || gift.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields.'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      final existingQuery = await FirebaseFirestore.instance
          .collection('applications')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (existingQuery.docs.isNotEmpty) {
        scaffoldMessenger.showSnackBar(
          const SnackBar(content: Text('You have already submitted an application. Please check your status instead.', style: TextStyle(color: Colors.white)), backgroundColor: Colors.orange),
        );
        return; // Stop the function here
      }
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      final fcmToken = await messaging.getToken();
      await FirebaseFirestore.instance.collection('applications').add({
        'name': name,
        'email': email,
        'gift': gift,
        'status': 'pending',
        'submittedAt': Timestamp.now(),
        'fcmToken': fcmToken,
      });

      if(mounted) {
        scaffoldMessenger.showSnackBar(
          const SnackBar(content: Text('Application submitted! We will be in touch.', style: TextStyle(color: Colors.white),), backgroundColor: Colors.green),
        );
        navigator.pop();
      }

    } catch (e) {
      if (mounted) {
        scaffoldMessenger.showSnackBar(
          const SnackBar(content: Text('Something went wrong. Please try again.', style: TextStyle(color: Colors.white),), backgroundColor: Colors.red),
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
      appBar: AppBar(
        title: const Text('Request Access'),
      ),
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
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Image.asset(
                      'assets/images/logo.png',
                      height: 120, // Adjust the size as you see fit
                    ),
                    const SizedBox(height: 30),
                    const Text(
                      'Join the Waitlist',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 40),
                    TextField(controller: _nameController, decoration: const InputDecoration(labelText: 'Name')),
                    const SizedBox(height: 20),
                    TextField(controller: _emailController, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _giftController,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Your Gift or Offering',
                        hintText: 'What unique gift or offering do you bring to the 144K community?',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 40),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _submitApplication,
                      child: _isLoading ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 3, color: Colors.black),
                      ) : const Text('SUBMIT APPLICATION'),
                    )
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