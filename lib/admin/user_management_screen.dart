// In lib/admin/user_management_screen.dart

import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  Future<void> _manageUserStatus(String userId, String userName, String newStatus) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    try {
      final callable = FirebaseFunctions.instance.httpsCallable('manageUserStatus');
      final result = await callable.call({
        'userId': userId,
        'newStatus': newStatus, // We tell the function what to do
      });
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text(result.data['message'], style: TextStyle(color: Colors.white),), backgroundColor: Colors.green),
      );
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}', style: TextStyle(color: Colors.white),), backgroundColor: Colors.red),
      );
    }
  }

  // This is the new, improved confirmation dialog
  void _showManageUserDialog(String userId, String userName, String currentStatus) {
    showDialog(
      context: context,
      barrierColor: Colors.black38,
      builder: (context) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: AlertDialog(
          backgroundColor: Colors.white10,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Colors.white24)),
          title: Text("Manage User: $userName", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
          content: Text(
            "Current Status: ${currentStatus[0].toUpperCase()}${currentStatus.substring(1)}",
            style: TextStyle(color: currentStatus == 'suspended' ? Colors.orange : Colors.white70),
          ),
          // --- NEW: The actions now change based on the user's status ---
          actions: <Widget>[
            if (currentStatus == 'active')
              TextButton(
                child: const Text("Suspend User", style: TextStyle(color: Colors.orange)),
                onPressed: () {
                  Navigator.of(context).pop();
                  _manageUserStatus(userId, userName, 'suspended');
                },
              ),
            if (currentStatus == 'suspended')
              TextButton(
                child: const Text("Unsuspend User", style: TextStyle(color: Colors.green)),
                onPressed: () {
                  Navigator.of(context).pop();
                  _manageUserStatus(userId, userName, 'active');
                },
              ),
            TextButton(
              child: const Text("Delete Permanently", style: TextStyle(color: Colors.redAccent)),
              onPressed: () {
                Navigator.of(context).pop();
                _manageUserStatus(userId, userName, 'deleted');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // --- NEW: Transparent background to see the gradient ---
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('User Management'),
      ),
      body: Stack(
        children: [
          // --- NEW: Added the app's gradient background ---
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
                .where('role', isEqualTo: 'member')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text('No users found.'));
              }
              final users = snapshot.data!.docs;
              return ListView.builder(
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final user = users[index];
                  final data = user.data() as Map<String, dynamic>;
                  final name = data['name'] ?? 'No Name';
                  final email = data['email'] ?? 'No Email';
                  final groupId = data['groupId'] ?? 'N/A';
                  final status = data['status'] ?? 'active';

                  // --- NEW: Themed Card ---
                  return Card(
                    color: Colors.black.withAlpha(51),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.white.withAlpha(26)),
                    ),
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: ListTile(
                      title: Row(
                        children: [
                          Text(name, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                          const SizedBox(width: 8),
                          // --- NEW: Status Badge ---
                          if (status == 'suspended')
                            const Icon(Icons.shield, color: Colors.orange, size: 16),
                        ],
                      ),
                      subtitle: Text(
                          'Email: $email\nGroup ID: $groupId',
                          style: const TextStyle(color: Colors.white70)
                      ),
                      isThreeLine: true,
                      trailing: IconButton(
                        icon: const Icon(Icons.manage_accounts, color: Colors.grey),
                        onPressed: () => _showManageUserDialog(user.id, name, status),
                        tooltip: 'Manage User',
                      ),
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