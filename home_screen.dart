// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/event_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import 'main_navigation.dart';
import 'file_display_screen.dart';
import 'all_courses_screen.dart'; 
import '../widgets/custom_drawer.dart';
import 'day_view_screen.dart';
import '../widgets/right_diagonal_clipper.dart';

class HomePageScreen extends ConsumerWidget {
  const HomePageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text("Please log in.")));
    }

    return Scaffold(
      endDrawer: const CustomDrawer(),
      body: Stack(
        children: [
          Container(color: Theme.of(context).scaffoldBackgroundColor),
          
          ClipPath(
            clipper: RightDiagonalClipper(),
            child: Container(
              height: 450,
              color: Theme.of(context).primaryColor,
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                _buildCustomAppBar(context),
                Expanded(
                  child: StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator(color: Colors.white));
                      }
                      if (!snapshot.hasData || !snapshot.data!.exists) {
                        return const Center(child: Text("Loading profile..."));
                      }

                      final userModel = UserModel.fromMap(snapshot.data!.id, snapshot.data!.data() as Map<String, dynamic>);
                      final programId = userModel.programName;

                      final programName = userModel.programName;
                      
                      return _ExistingUserDashboard(user: userModel);
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Image.asset('assets/images/fsh_logo.png', height: 32),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Fanshawe Study Hub',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    'Your Academic Companion',
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu_rounded, color: Colors.white),
              onPressed: () => Scaffold.of(context).openEndDrawer(),
              tooltip: 'Open Menu',
            ),
          ),
        ],
      ),
    );
  }
}

class _ExistingUserDashboard extends StatelessWidget {
  final UserModel user;
  const _ExistingUserDashboard({required this.user});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      children: [
        _UserWelcomeCard(user: user),
        const SizedBox(height: 24),
        _buildSectionHeader(
          context,
          title: 'My Courses',
          onViewAllPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AllCoursesScreen()),
            );
          },
        ),
        const SizedBox(height: 12),
        _buildRecentCourses(user.id),
        const SizedBox(height: 24),
        _buildSectionHeader(context, title: 'Upcoming Reminders'),
        const SizedBox(height: 12),
        _buildUpcomingReminders(user.id),
      ],
    );
  }

  Widget _buildSectionHeader(BuildContext context, {required String title, VoidCallback? onViewAllPressed}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(title, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
        if (onViewAllPressed != null)
          TextButton(
            onPressed: onViewAllPressed,
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
            ),
            child: const Text('View All'),
          ),
      ],
    );
  }

  Widget _buildRecentCourses(String userId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirestoreService.getRecentFiles(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const _EmptyStateCard(
            message: 'Your recently updated courses will appear here.',
            icon: Icons.folder_open_outlined,
          );
        }
        
        final Map<String, Map<String, dynamic>> recentCourses = {};
        for (var doc in snapshot.data!.docs) {
          final data = doc.data() as Map<String, dynamic>;
          final courseCode = data['courseCode'];
          if (courseCode != null && !recentCourses.containsKey(courseCode)) {
            recentCourses[courseCode] = data;
          }
        }

        final courses = recentCourses.values.toList();

        return SizedBox(
          height: 110,
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            scrollDirection: Axis.horizontal,
            itemCount: courses.length,
            itemBuilder: (context, index) {
              final courseData = courses[index];
              return _RecentCourseCard(courseData: courseData);
            },
          ),
        );
      },
    );
  }

  Widget _buildUpcomingReminders(String userId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirestoreService.getUpcomingEvents(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const _EmptyStateCard(
            message: 'You have no upcoming deadlines in the next 7 days.',
            icon: Icons.event_available_outlined,
          );
        }
        final events = snapshot.data!.docs.map((doc) => Event.fromFirestore(doc as DocumentSnapshot<Map<String, dynamic>>)).toList();
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: events.length,
          itemBuilder: (context, index) {
            final event = events[index];
            return _ReminderCard(event: event);
          },
        );
      },
    );
  }
}

// --- ALL HELPER WIDGETS ARE NOW FULLY IMPLEMENTED BELOW ---

class _UserWelcomeCard extends StatelessWidget {
  final UserModel user;
  const _UserWelcomeCard({required this.user});

  String getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shadowColor: Colors.black.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 24,
              child: Icon(Icons.person_outline),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(getGreeting(), style: GoogleFonts.poppins(fontSize: 14)),
                Text(
                  user.displayName,
                  style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  user.studentId ?? 'Student',
                  style: GoogleFonts.poppins(fontSize: 12, color: Theme.of(context).textTheme.bodySmall?.color),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentCourseCard extends StatelessWidget {
  final Map<String, dynamic> courseData;
  const _RecentCourseCard({required this.courseData});

  @override
  Widget build(BuildContext context) {
    final String courseCode = courseData['courseCode'] ?? 'N/A';
    final String programName = courseData['program'] ?? 'Unknown Program';
    final String userId = courseData['userId'] ?? '';

    return GestureDetector(
      onTap: () {
        if (userId.isNotEmpty) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => FileDisplayScreen(
                courseCode: courseCode,
                courseName: programName,
                userId: userId,
              ),
            ),
          );
        }
      },
      child: Card(
        child: SizedBox(
          width: 160,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 6,
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        courseCode,
                        style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        programName,
                        style: GoogleFonts.poppins(fontSize: 12, color: Theme.of(context).textTheme.bodySmall?.color),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final Event event;
  const _ReminderCard({required this.event});

  String _getFormattedDueDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final eventDay = DateTime(date.year, date.month, date.day);

    if (eventDay == today) return 'Due Today';
    if (eventDay == tomorrow) return 'Due Tomorrow';
    return 'Due ${DateFormat('E, MMM d').format(date)}';
  }

  @override
  Widget build(BuildContext context) {
    final dueDateText = _getFormattedDueDate(event.eventTime);
    final isDueSoon = dueDateText == 'Due Today' || dueDateText == 'Due Tomorrow';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: event.color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.assignment_turned_in_outlined, color: event.color),
        ),
        title: Text(event.eventName, style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        subtitle: Text(
          '${DateFormat.jm().format(event.eventTime)} - ${DateFormat.jm().format(event.endTime)}',
          style: GoogleFonts.poppins(),
        ),
        trailing: Chip(
          label: Text(dueDateText),
          backgroundColor: isDueSoon ? Theme.of(context).primaryColor.withOpacity(0.15) : Theme.of(context).colorScheme.surfaceVariant,
          labelStyle: TextStyle(
            color: isDueSoon ? Theme.of(context).primaryColor : Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.bold,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DayViewScreen(initialDate: event.eventTime),
            ),
          );
        },
      ),
    );
  }
}

class _NewUserWelcomeView extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.school_outlined, size: 80, color: Theme.of(context).primaryColor.withOpacity(0.3)),
          const SizedBox(height: 20),
          Text('Welcome to Study Hub!', textAlign: TextAlign.center, style: GoogleFonts.montserrat(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text('Get started by selecting your program in the Modules tab.', textAlign: TextAlign.center, style: GoogleFonts.inter(fontSize: 16)),
          const SizedBox(height: 30),
          ElevatedButton.icon(
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('Set Up Your Courses'),
            onPressed: () => ref.read(mainNavigationProvider.notifier).state = 1,
          )
        ],
      ),
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  final String message;
  final IconData icon;
  const _EmptyStateCard({required this.message, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).cardColor.withOpacity(0.5),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
        child: Column(
          children: [
            Icon(icon, size: 40, color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.5)),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: GoogleFonts.inter()),
          ],
        ),
      ),
    );
  }
}