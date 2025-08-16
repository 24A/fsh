// lib/widgets/custom_drawer.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../screens/login_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/notifications_screen.dart';

class CustomDrawer extends ConsumerStatefulWidget {
  const CustomDrawer({super.key});

  @override
  ConsumerState<CustomDrawer> createState() => _CustomDrawerState();
}

class _CustomDrawerState extends ConsumerState<CustomDrawer> {
  bool _isLoggingOut = false;

  Future<void> _safeCloseHiveBoxFor(User? user) async {
    if (user == null) return;
    final boxName = 'calculations_${user.uid}';
    try {
      if (Hive.isBoxOpen(boxName)) {
        await Hive.box(boxName).close();
      } else if (await Hive.boxExists(boxName)) {
        final box = await Hive.openBox(boxName);
        await box.close();
      }
    } catch (_) {}
  }

  Future<void> _signOut(BuildContext context) async {
    setState(() => _isLoggingOut = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      await _safeCloseHiveBoxFor(user);
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (Route<dynamic> route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to log out: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isLoggingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser == null) {
      return const Drawer(child: Center(child: Text('Not logged in.')));
    }

    return Drawer(
      width: MediaQuery.of(context).size.width * 0.85,
      child: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(authUser.uid)
            .snapshots(),
        builder: (context, snapshot) {
          String displayName = 'Loading...';
          if (snapshot.connectionState == ConnectionState.active && snapshot.hasData) {
            final userData = snapshot.data!.data() as Map<String, dynamic>?;
            displayName = userData?['displayName'] ?? authUser.email?.split('@').first ?? 'User';
          }

          return CustomScrollView(
            slivers: [
              // Header area paints red behind the status bar
              SliverToBoxAdapter(
                child: Container(
                  color: Colors.red.shade700,
                  child: SafeArea(
                    bottom: false,
                    child: _buildDrawerHeader(context, displayName),
                  ),
                ),
              ),

              // Menu items
              SliverToBoxAdapter(child: _buildMenuList(context)),

              // Footer + logout pinned to bottom when space allows,
              // becomes scrollable when content overflows.
              SliverFillRemaining(
                hasScrollBody: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Divider(height: 1),
                    _MenuListItem(
                      icon: Icons.logout,
                      title: 'Logout',
                      subtitle: 'Sign out of your account',
                      isLoading: _isLoggingOut,
                      onTap: () => _signOut(context),
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(context).viewPadding.bottom + 8,
                      ),
                      child: _buildDrawerFooter(),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDrawerHeader(BuildContext context, String displayName) {
    final String initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U';
    return Container(
      padding: const EdgeInsets.only(top: 50, bottom: 30),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Menu', style: GoogleFonts.poppins(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.of(context).pop()),
              ],
            ),
          ),
          const SizedBox(height: 20),
          CircleAvatar(
            radius: 35,
            backgroundColor: Colors.white.withOpacity(0.9),
            child: Text(initial, style: GoogleFonts.montserrat(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.red.shade700)),
          ),
          const SizedBox(height: 12),
          Text(displayName, style: GoogleFonts.poppins(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Chip(
            label: Text('STUDENT', style: GoogleFonts.poppins(color: Colors.red.shade800, fontSize: 12, fontWeight: FontWeight.bold)),
            backgroundColor: Colors.white.withOpacity(0.9),
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuList(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          _MenuListItem(
            icon: Icons.person_outline_rounded,
            title: 'Profile',
            subtitle: 'View and edit your profile',
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen()));
            },
          ),
          _MenuListItem(
            icon: Icons.notifications_none_rounded,
            title: 'Notifications',
            subtitle: 'Manage your notifications',
            hasBadge: true,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const NotificationsScreen()));
            },
          ),
          _MenuListItem(
            icon: Icons.settings_outlined,
            title: 'Settings',
            subtitle: 'App preferences',
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsScreen()));
            },
          ),
          const Divider(height: 32),
          _MenuListItem(
            icon: Icons.help_outline_rounded,
            title: 'Help & Support',
            subtitle: 'Get assistance',
            onTap: () {
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerFooter() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Text('Version 1.0.0', textAlign: TextAlign.center, style: GoogleFonts.poppins(color: Colors.grey.shade500, fontSize: 12)),
    );
  }
}

class _MenuListItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool hasBadge;
  final bool isLoading;

  const _MenuListItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.hasBadge = false,
    this.isLoading = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).textTheme.bodyLarge?.color;
    final subtitleColor = Theme.of(context).textTheme.bodySmall?.color;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      leading: isLoading ? const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(icon, size: 28, color: color?.withOpacity(0.7)),
      title: Text(title, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: GoogleFonts.poppins(fontSize: 14, color: subtitleColor)),
      trailing: hasBadge ? Chip(label: const Text('New'), backgroundColor: Colors.red.shade100, labelStyle: TextStyle(color: Colors.red.shade800, fontWeight: FontWeight.bold)) : null,
      onTap: isLoading ? null : onTap,
    );
  }
}
