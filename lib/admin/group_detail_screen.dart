// In lib/admin/group_detail_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class GroupDetailScreen extends StatelessWidget {
  final String groupId;
  final String? highlightedUserId; // This will receive the new user's ID

  const GroupDetailScreen({super.key, required this.groupId, this.highlightedUserId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text('Group Members'),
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
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .where('groupId', isEqualTo: groupId)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text('No members found in this group.'));
              }

              final members = snapshot.data!.docs;

              return ListView.builder(
                padding: const EdgeInsets.all(8.0),
                itemCount: members.length,
                itemBuilder: (context, index) {
                  final member = members[index];
                  final memberData = member.data() as Map<String, dynamic>;
                  final name = memberData['name'] ?? 'No Name';
                  final email = memberData['email'] ?? 'No Email';

                  // --- THIS IS THE HIGHLIGHTING LOGIC ---
                  final bool isNewMember = member.id == highlightedUserId;

                  return Card(
                    // If it's the new member, give them a highlighted background
                    color: isNewMember ? Theme.of(context).primaryColor.withAlpha(40) : Colors.black.withAlpha(51),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        // If it's the new member, give them a gold border
                        color: isNewMember ? Theme.of(context).primaryColor : Colors.white.withAlpha(26),
                      ),
                    ),
                    margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: ListTile(
                      leading: const Icon(Icons.person, color: Colors.white70),
                      title: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      subtitle: Text(email, style: const TextStyle(color: Colors.white70)),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}