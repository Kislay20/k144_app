// In lib/screens/status_check_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class StatusCheckScreen extends StatefulWidget {
  final String? email;
  const StatusCheckScreen({super.key, this.email});

  @override
  State<StatusCheckScreen> createState() => _StatusCheckScreenState();
}

class _StatusCheckScreenState extends State<StatusCheckScreen> {
  final _emailController = TextEditingController();
  bool _isLoading = false;
  Map<String, dynamic>? _applicationData;

  @override
  void initState() {
    super.initState();
    // If an email was passed from the notification, auto-check the status
    if (widget.email != null) {
      _emailController.text = widget.email!;
      // We call this after the first frame to ensure the UI is ready
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _checkStatus();
        }
      });
    }
  }

  Future<void> _checkStatus() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) return;
    setState(() { _isLoading = true; _applicationData = null; });

    final scaffoldMessenger = ScaffoldMessenger.of(context);

    try {
      final query = await FirebaseFirestore.instance
          .collection('applications')
          .where('email', isEqualTo: email)
          .orderBy('submittedAt', descending: true)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        setState(() {
          _applicationData = query.docs.first.data();
        });
      } else {
        setState(() {
          _applicationData = {'status': 'not_found'};
        });
      }
    } catch (e) {
      scaffoldMessenger.showSnackBar(const SnackBar(content: Text('An error occurred.', style: TextStyle(color: Colors.white)), backgroundColor: Colors.red));
    } finally {
      // The 'mounted' check here fixes the button getting stuck
      if (mounted) {
        setState(() { _isLoading = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Check Application Status')),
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
              padding: const EdgeInsets.all(25.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Image.asset(
                    'assets/images/logo.png',
                    height: 120, // Adjust the size as you see fit
                  ),
                  const SizedBox(height: 30),
                  const Text("Enter the email you used to apply.", textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: Colors.white70)),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _checkStatus,
                    child: _isLoading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.black)) : const Text('CHECK STATUS'),
                  ),
                  const SizedBox(height: 40),
                  if (_applicationData != null)
                    _buildStatusCard(_applicationData!),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(Map<String, dynamic> data) {
    String status = data['status'];
    String title = "Status";
    String message = "";
    IconData icon = Icons.help_outline;
    Color color = Colors.blue;
    String? inviteCode = data['inviteCode'];

    switch (status) {
      case 'accepted':
        title = "Congratulations! You're In.";
        message = "Use the invite code below to sign up. Welcome to the circle.";
        icon = Icons.check_circle_outline;
        color = Colors.green;
        break;
      case 'rejected':
        title = "Application Update";
        message = "Thank you for your interest. At this time, we are unable to accept your application.";
        icon = Icons.highlight_off;
        color = Colors.red;
        break;
      case 'pending':
        title = "Application Pending";
        message = "Your application is still under review. We appreciate your patience.";
        icon = Icons.hourglass_empty;
        color = Colors.orange;
        break;
      case 'not_found':
        title = "Not Found";
        message = "We couldn't find an application associated with that email address.";
        icon = Icons.error_outline;
        color = Colors.grey;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withAlpha(26),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 40),
          const SizedBox(height: 10),
          Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
          if (status == 'accepted' && inviteCode != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              margin: const EdgeInsets.only(top: 16),
              decoration: BoxDecoration(
                color: Colors.black.withAlpha(51), // A semi-transparent background
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min, // Keep the row compact
                children: [
                  Text(
                    inviteCode,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    icon: const Icon(Icons.copy, size: 20),
                    color: Colors.white70,
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: inviteCode));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Invite code copied to clipboard!', style: TextStyle(color: Colors.white)),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}