// In lib/screens/home_screen.dart
import 'dart:ui';
import 'package:animated_gradient/animated_gradient.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:k144_app/admin/admin_hub_screen.dart';
import 'package:k144_app/screens/change_password_screen.dart';
import 'package:k144_app/screens/invite_screen.dart';
import 'package:k144_app/utils/fade_page_route.dart';
import 'package:badges/badges.dart' as badges;

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null)
      return const Scaffold(body: Center(child: Text("Not logged in.")));

    return Scaffold(
      backgroundColor: Colors.transparent, // Solid dark background
      // Use a CustomScrollView to combine different scrolling elements
      body: AnimatedGradient(
        colors: const [Color(0xFF000000), Color(0xFF1A237E)],
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(currentUser.uid)
              .snapshots(),
          builder: (context, userSnapshot) {
            if (!userSnapshot.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            final userData = userSnapshot.data!.data() as Map<String, dynamic>?;
            final groupId = userData?['groupId'] as String?;

            return CustomScrollView(
              slivers: [
                _buildSliverAppBar(context, userData),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildGreatAwakeningCard(context),
                        const SizedBox(height: 24),
                        const Text(
                          "YOUR CIRCLE",
                          style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (groupId != null) _buildGroupMembersGrid(groupId),
              ],
            );
          },
        ),
      ),
    );
  }

  // --- NEW: Personalized Header ---
  SliverAppBar _buildSliverAppBar(BuildContext context, Map<String, dynamic>? userData) {
    final name = userData?['name'] ?? 'Member';
    final uidSnippet = userData?['uid']?.substring(0, 7) ?? '';
    final joinDate = (userData?['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    final daysInCircle = DateTime.now().difference(joinDate).inDays;
    final bool isAdmin = userData?['role'] == 'admin';

    // --- FIX #1: Correct grammar for "day" vs "days" ---
    final String daysText = daysInCircle == 1 ? '1 day' : '$daysInCircle days';

    return SliverAppBar(
      backgroundColor: Colors.transparent,
      pinned: true,
      expandedHeight: 180.0,
      actions: [
        IconButton(
          icon: const FaIcon(FontAwesomeIcons.gift, size: 20),
          tooltip: 'Invites',
          onPressed: () => Navigator.push(
            context,
            FadePageRoute(child: const InviteScreen()),
          ),
        ),
        if (isAdmin) _buildAdminButton(context),
        // Add other actions like settings or logout here
        IconButton(
          icon: const FaIcon(FontAwesomeIcons.gear),
          onPressed: () => Navigator.push(
            context,
            FadePageRoute(child: const ChangePasswordScreen()),
          ),
        ),
        IconButton(
          icon: const FaIcon(FontAwesomeIcons.rightFromBracket),
          onPressed: () {
            showDialog(
              context: context,
              barrierColor: Colors.black38,
              builder: (BuildContext dialogContext) {
                return BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                  child: AlertDialog(
                    backgroundColor: Colors.white10,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.white24),
                    ),
                    title: const Text(
                      "Log Out",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    content: const Text(
                      "Are you sure you want to log out?",
                      style: TextStyle(color: Colors.white70),
                    ),
                    actions: <Widget>[
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: Theme.of(context).primaryColor,
                          ),
                          foregroundColor: Theme.of(context).primaryColor,
                        ),
                        child: const Text("Cancel"),
                        onPressed: () => Navigator.of(dialogContext).pop(),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text("Log Out"),
                        onPressed: () async {
                          final navigator = Navigator.of(dialogContext);
                          await FirebaseAuth.instance.signOut();
                          navigator.pop();
                        },
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Padding(
          padding: const EdgeInsets.only(top: 80, left: 16, right: 16, bottom: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 35,
                backgroundColor: Theme.of(context).primaryColor,
                child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?', style: const TextStyle(fontSize: 28, color: Colors.black)),
              ),
              const SizedBox(width: 16),
              // --- FIX #2: Wrap the Column with Expanded to prevent overflow ---
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 4),
                    Text(
                      // Use the new, grammatically correct text
                      "Awakened soul #$uidSnippet\n${daysInCircle == 0 ? 'Joined today' : '$daysText in the circle'}",
                      style: const TextStyle(color: Colors.white70, height: 1.4),
                    ),
                  ],
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  // --- NEW: Community Progress Card ---
  Widget _buildGreatAwakeningCard(BuildContext context) {
    return Card(
      color: Colors.black.withAlpha(51),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.white.withAlpha(26)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                FaIcon(
                  FontAwesomeIcons.trophy,
                  color: Theme.of(context).primaryColor,
                  size: 16,
                ),
                const SizedBox(width: 8),
                const Text(
                  "The Great Awakening",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('metadata')
                  .doc('userCount')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const LinearProgressIndicator();
                final count = snapshot.data?.data() as Map<String, dynamic>?;
                final totalUsers = count?['total'] ?? 0;
                final progress = totalUsers / 144000.0;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.white10,
                      color: Theme.of(context).primaryColor,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Progress to 144,000: $totalUsers (${(progress * 100).toStringAsFixed(4)}%)",
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // --- UPDATED: Group Members Grid ---
  Widget _buildGroupMembersGrid(String groupId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('groupId', isEqualTo: groupId)
          .snapshots(),
      builder: (context, groupSnapshot) {
        if (!groupSnapshot.hasData)
          return const SliverToBoxAdapter(
            child: Center(child: CircularProgressIndicator()),
          );
        final members = groupSnapshot.data!.docs;
        return SliverPadding(
          padding: const EdgeInsets.all(16.0),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              final memberData = members[index].data() as Map<String, dynamic>;
              return AnimationConfiguration.staggeredGrid(
                position: index,
                columnCount: 3,
                duration: const Duration(milliseconds: 500),
                child: ScaleAnimation(
                  child: FadeInAnimation(
                    child: MemberTile(
                      name: memberData['name'] ?? 'Unknown',
                      index: index,
                    ),
                  ),
                ),
              );
            }, childCount: members.length),
          ),
        );
      },
    );
  }

  Widget _buildAdminButton(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('applications')
          .where('status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, snapshot) {
        final pendingCount = snapshot.data?.docs.length ?? 0;
        return badges.Badge(
          showBadge: pendingCount > 0,
          position: badges.BadgePosition.topEnd(top: 0, end: 3),
          badgeContent: Text(
            pendingCount.toString(),
            style: const TextStyle(color: Colors.white, fontSize: 10),
          ),
          child: IconButton(
            icon: const FaIcon(FontAwesomeIcons.shieldHalved),

            onPressed: () => Navigator.push(
              context,
              FadePageRoute(child: const AdminHubScreen()),
            ),
          ),
        );
      },
    );
  }
}

// Simplified MemberTile for this context
class MemberTile extends StatefulWidget {
  final String name;
  final int index;
  const MemberTile({super.key, required this.name, required this.index});
  @override
  State<MemberTile> createState() => _MemberTileState();
}

class _MemberTileState extends State<MemberTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));
    Future.delayed(Duration(milliseconds: widget.index * 100), () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(13),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: Colors.white10,
              child: Text(
                widget.name.isNotEmpty ? widget.name[0].toUpperCase() : '?',
                style: const TextStyle(
                  fontSize: 24,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}
