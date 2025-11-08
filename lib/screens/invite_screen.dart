// In lib/screens/invite_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:share_plus/share_plus.dart'; // Import the new package

class InviteScreen extends StatelessWidget {
  const InviteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Your Invites'),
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
          Column(
            children: [
              // --- NEW: An introductory header for better UX ---
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  "Each code grants one person access to the circle. Share wisely.",
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('inviteCodes')
                      .where('generatedBy', isEqualTo: userId)
                      .where('isUsed', isEqualTo: false)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.card_giftcard, size: 60, color: Colors.white30),
                            SizedBox(height: 16),
                            Text(
                              "You have no available invites.",
                              style: TextStyle(fontSize: 18, color: Colors.white70),
                            ),
                          ],
                        ),
                      );
                    }
                    return ListView(
                      padding: const EdgeInsets.all(16.0),
                      children: snapshot.data!.docs.map((doc) {
                        return InviteCodeCard(code: doc['code']);
                      }).toList(),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


class InviteCodeCard extends StatelessWidget {
  final String code;
  const InviteCodeCard({super.key, required this.code});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16.0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(13),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          // --- NEW: An icon to make the card more visually appealing ---
          FaIcon(FontAwesomeIcons.ticket, color: Theme.of(context).primaryColor, size: 30),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              code,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: 4,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 8),
          // --- NEW: The Share button ---
          IconButton(
            icon: const Icon(Icons.share),
            color: Colors.white70,
            tooltip: 'Share Code',
            onPressed: () {
              final shareText = "You're invited to join 144K. Use my invite code: $code";
              Share.share(shareText); // This opens the native share dialog
            },
          ),
          IconButton(
            icon: const Icon(Icons.copy, size: 20),
            color: Colors.white70,
            tooltip: 'Copy Code',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: code));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Copied to clipboard!', style: TextStyle(color: Colors.white)),
                  backgroundColor: Colors.green,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}