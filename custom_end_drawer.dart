import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CustomEndDrawer extends StatelessWidget {
  const CustomEndDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Container(
        color: Colors.white,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _buildDrawerHeader(context),
            const SizedBox(height: 16),
            _buildDrawerItem(
              icon: Icons.notifications_outlined,
              text: 'Notifications',
              onTap: () {
                Navigator.pop(context);
                
              },
            ),
            _buildDrawerItem(
              icon: Icons.search,
              text: 'Search',
              onTap: () {
                Navigator.pop(context);
               
              },
            ),
            _buildDrawerItem(
              icon: Icons.info_outline,
              text: 'App Info',
              onTap: () {
                Navigator.pop(context);
                
              },
            ),
            const Divider(height: 32, thickness: 1, indent: 16, endIndent: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'Quick Actions',
                style: GoogleFonts.inter(
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(height: 10),
            _buildDrawerItem(
              icon: Icons.add_task,
              text: 'Add New Task',
              onTap: () {
                Navigator.pop(context);
                
              },
            ),
            _buildDrawerItem(
              icon: Icons.event_available,
              text: 'Add New Event',
              onTap: () {
                Navigator.pop(context);
                
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerHeader(BuildContext context) {
    return Container(
      height: 120,
      padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
      decoration: BoxDecoration(
        color: Colors.red.shade700,
      ),
      child: Align(
        alignment: Alignment.bottomLeft,
        child: Text(
          'Quick Menu',
          style: GoogleFonts.montserrat(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String text,
    required GestureTapCallback onTap,
    Color? color,
  }) {
    return ListTile(
      leading: Icon(icon, color: color ?? Colors.grey.shade800, size: 26),
      title: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: color ?? Colors.grey.shade800,
        ),
      ),
      onTap: onTap,
    );
  }
}