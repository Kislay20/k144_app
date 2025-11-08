// In lib/admin/admin_hub_screen.dart
import 'package:animated_gradient/animated_gradient.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:k144_app/admin/admin_screen.dart';
import 'package:k144_app/admin/group_overview_screen.dart';
import 'package:k144_app/admin/user_management_screen.dart';
import 'package:k144_app/utils/fade_page_route.dart';

class AdminHubScreen extends StatelessWidget {
  const AdminHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Admin Hub')),
      body: AnimatedGradient(
        colors: const [Color(0xFF000000), Color(0xFF1A237E)],
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.4,
                children: [
                  // --- FIX: Each card now has its own specific StreamBuilder ---
                  _buildStatCard(
                    context: context, // Pass context for theme
                    title: 'Awakened Souls',
                    subtitle: 'Total members in the circle',
                    icon: FontAwesomeIcons.users,
                    stream: FirebaseFirestore.instance.collection('metadata').doc('userCount').snapshots(),
                    isDoc: true,
                  ),
                  _buildStatCard(
                    context: context,
                    title: 'On the Threshold',
                    subtitle: 'Applications need review',
                    icon: FontAwesomeIcons.hourglassHalf,
                    stream: FirebaseFirestore.instance.collection('applications').where('status', isEqualTo: 'pending').snapshots(),
                  ),
                  _buildStatCard(
                    context: context,
                    title: 'Circles Formed',
                    subtitle: 'Active groups of 12',
                    icon: FontAwesomeIcons.circleNodes,
                    stream: FirebaseFirestore.instance.collection('groups').snapshots(),
                  ),
                  _buildStatCard(
                    context: context,
                    title: 'Awakening',
                    subtitle: 'Journey to 144,000',
                    icon: FontAwesomeIcons.chartLine,
                    stream: FirebaseFirestore.instance.collection('metadata').doc('userCount').snapshots(),
                    isDoc: true,
                    isProgress: true,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  // --- FIX: Added the missing 'subtitle' to each call ---
                  _buildHubTile(context: context, icon: FontAwesomeIcons.solidFileLines, title: 'Application Dashboard', subtitle: 'Accept or reject new applicants.', onTap: () => Navigator.push(context, FadePageRoute(child: const AdminScreen()))),
                  _buildHubTile(context: context, icon: FontAwesomeIcons.users, title: 'User Management', subtitle: 'Suspend or delete existing users.', onTap: () => Navigator.push(context, FadePageRoute(child: const UserManagementScreen()))),
                  _buildHubTile(context: context, icon: FontAwesomeIcons.circleNodes, title: 'Group Overview', subtitle: 'View all groups and their members.', onTap: () => Navigator.push(context, FadePageRoute(child: const GroupOverviewScreen()))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- FIX: This widget is now smarter and handles both types of streams ---
  Widget _buildStatCard({
    required BuildContext context, // Now requires context
    required String title,
    required String subtitle,
    required IconData icon,
    required Stream<dynamic> stream,
    bool isDoc = false,
    bool isProgress = false,
  }) {
    return Card(
      color: Colors.black.withAlpha(51),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.w500)),
            Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                StreamBuilder<dynamic>(
                  stream: stream,
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Text("...", style: TextStyle(fontSize: 28, color: Colors.white, fontWeight: FontWeight.bold));

                    int count = 0;
                    if (isDoc && snapshot.data!.exists) {
                      count = (snapshot.data!.data() as Map<String, dynamic>?)?['total'] ?? 0;
                    } else if (!isDoc && snapshot.data != null) {
                      count = snapshot.data!.docs.length;
                    }

                    String displayValue = count.toString();
                    if (isProgress) {
                      displayValue = "${(count / 144000 * 100).toStringAsFixed(2)}%";
                    }

                    // This makes the text shrink if it's too wide
                    return Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          displayValue,
                          style: const TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.bold),
                          maxLines: 1,
                        ),
                      ),
                    );
                  },
                ),
                // --- THIS IS THE FIX ---
                // The icon now uses your app's primary (gold) color
                FaIcon(icon, size: 24, color: Theme.of(context).primaryColor),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --- FIX #2: The Themed Card ---
  // This helper widget is now styled to match your app's professional, dark theme.
  Widget _buildHubTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      color: Colors.black.withAlpha(51), // Semi-transparent "glassy" background
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.white.withAlpha(26)), // Subtle border
      ),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: FaIcon(icon, size: 22, color: Theme.of(context).primaryColor), // Gold icon
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        subtitle: Text(subtitle, style: const TextStyle(color: Colors.white70)),
        onTap: onTap,
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.white70),
      ),
    );
  }
}