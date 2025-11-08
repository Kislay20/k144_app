// In lib/screens/admin_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:k144_app/admin/user_management_screen.dart';

import '../utils/fade_page_route.dart';
import 'group_overview_screen.dart';

class AdminScreen extends StatefulWidget {
  final String initialTab;
  const AdminScreen({super.key, this.initialTab = 'pending'});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  String _filterStatus = 'pending';

  @override
  void initState() {
    super.initState();
    // NEW: Set the initial state from the widget's parameter
    _filterStatus = widget.initialTab;
  }

  Future<void> _acceptApplication(String docId) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    await FirebaseFirestore.instance.collection('applications').doc(docId).update({'status': 'accepted'});
    scaffoldMessenger.showSnackBar(
      const SnackBar(content: Text('Application Accepted!',  style: TextStyle(color: Colors.white),), backgroundColor: Colors.green),
    );
  }

  Future<void> _rejectApplication(String docId) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    await FirebaseFirestore.instance.collection('applications').doc(docId).update({'status': 'rejected'});
    scaffoldMessenger.showSnackBar(
      const SnackBar(content: Text('Application Rejected.', style: TextStyle(color: Colors.white),), backgroundColor: Colors.orange),
    );
  }

  Future<void> _deleteApplication(String docId) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    await FirebaseFirestore.instance.collection('applications').doc(docId).delete();
    scaffoldMessenger.showSnackBar(
      const SnackBar(content: Text('Application deleted. The user can now re-apply.', style: TextStyle(color: Colors.white),), backgroundColor: Colors.blue),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Application Dashboard'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50.0),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            child: SegmentedButton<String>(
              // FIX: Replaced .withOpacity() with a constant color
              style: SegmentedButton.styleFrom(
                backgroundColor: Colors.black26,
                foregroundColor: Colors.white70,
                selectedForegroundColor: Colors.black,
                selectedBackgroundColor: Theme.of(context).primaryColor,
              ),
              segments: const <ButtonSegment<String>>[
                ButtonSegment<String>(value: 'pending', label: Text('Pending'), icon: Icon(Icons.hourglass_top)),
                ButtonSegment<String>(value: 'rejected', label: Text('Rejected'), icon: Icon(Icons.do_not_disturb_on)),
              ],
              selected: {_filterStatus},
              onSelectionChanged: (Set<String> newSelection) {
                setState(() { _filterStatus = newSelection.first; });
              },
            ),
          ),
        ),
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
                .collection('applications')
                .where('status', isEqualTo: _filterStatus)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(child: Text("No $_filterStatus applications.", style: const TextStyle(fontSize: 18, color: Colors.white70)));
              }
              return ListView(
                padding: const EdgeInsets.all(8.0),
                children: snapshot.data!.docs.map((doc) => _buildApplicationCard(doc)).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildApplicationCard(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final name = data['name'] ?? 'No Name';
    final email = data['email'] ?? 'No Email';
    final gift = data['gift'] ?? 'No gift submitted.';

    return Card(
      // FIX: Replaced .withOpacity() with a constant color
      color: Colors.black26,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        // FIX: Replaced .withOpacity() with a constant color
        side: BorderSide(color: Colors.white10),
      ),
      margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 4),
            Text(email, style: const TextStyle(color: Colors.white70)),
            const Divider(color: Colors.white24, height: 24),
            const Text("Gift Submitted:", style: TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 4),
            Text(gift, style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: Colors.white)),
            const SizedBox(height: 16),

            // --- UPDATED: Themed action buttons ---
            if (_filterStatus == 'pending')
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                    icon: const Icon(Icons.close),
                    label: const Text("Reject"),
                    onPressed: () => _rejectApplication(doc.id),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.check),
                    label: const Text("Accept"),
                    onPressed: () => _acceptApplication(doc.id),
                  ),
                ],
              )
            else // If status is 'rejected'
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: Colors.grey[400]),
                  icon: const Icon(Icons.delete_forever, size: 18),
                  label: const Text("Delete Application"),
                  onPressed: () => _deleteApplication(doc.id),
                ),
              )
          ],
        ),
      ),
    );
  }
}