// lib/screens/modules_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

import 'module_detail_screen.dart';
import 'program_selection_screen.dart';
import '../widgets/custom_drawer.dart';

class ModuleScreen extends StatelessWidget {
  const ModuleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Center(child: Text("Not logged in."));

    return Scaffold(
      endDrawer: const CustomDrawer(),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
        builder: (context, userSnapshot) {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
            return const Center(child: Text("Could not load user profile."));
          }

          final userData = userSnapshot.data!.data() as Map<String, dynamic>;
          final programId = userData['programId'];
          final programName = userData['programName'];

          if (programId == null || programId.isEmpty) {
            return _NoProgramSelectedView();
          } else {
            return ModuleDisplayView(
              userId: user.uid,
              programId: programId,
              programName: programName,
            );
          }
        },
      ),
    );
  }
}

class _NoProgramSelectedView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
       appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('My Modules', style: GoogleFonts.montserrat(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.red.shade700,
        actions: [
          Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu_rounded, color: Colors.white),
              onPressed: () => Scaffold.of(context).openEndDrawer(),
              tooltip: 'Open Menu',
            ),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search, size: 80, color: Colors.grey.shade300),
              const SizedBox(height: 16),
              Text('No Program Selected', style: GoogleFonts.montserrat(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Please select a program to view your modules.', textAlign: TextAlign.center, style: GoogleFonts.inter(fontSize: 16, color: Colors.grey.shade600)),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ProgramSelectionScreen()),
                  );
                },
                child: const Text('Select Program'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ModuleDisplayView extends StatelessWidget {
  final String userId;
  final String programId;
  final String programName;

  const ModuleDisplayView({
    super.key,
    required this.userId,
    required this.programId,
    required this.programName,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('courses').doc(programId).snapshots(),
      builder: (context, courseSnapshot) {
        if (!courseSnapshot.hasData) return const Center(child: CircularProgressIndicator());
        if (!courseSnapshot.data!.exists) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Program not found.'),
                TextButton(
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const ProgramSelectionScreen()));
                  },
                  child: const Text('Select a different program'),
                )
              ],
            ),
          );
        }

        final courseData = courseSnapshot.data!.data() as Map<String, dynamic>;
        final fetchedProgramName = courseData['name'];
        final courses = List<Map<String, dynamic>>.from(courseData['courses']);
        final levels = courses.map((c) => c['level'].toString()).toSet().where((l) => l.isNotEmpty).toList();
        levels.sort();

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
              title: Text(fetchedProgramName, style: GoogleFonts.montserrat(fontWeight: FontWeight.bold)),
              automaticallyImplyLeading: false,
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const ProgramSelectionScreen()));
                  },
                  child: Text('Change', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
                Builder(
                  builder: (context) => IconButton(
                    icon: const Icon(Icons.menu_rounded),
                    onPressed: () => Scaffold.of(context).openEndDrawer(),
                    tooltip: 'Open Menu',
                  ),
                ),
              ],
            ),
            SliverPadding(
              padding: const EdgeInsets.all(16.0),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final levelName = levels[index];
                    return _LevelCard(
                      level: levelName,
                      programName: fetchedProgramName,
                      programId: programId,
                      userId: userId,
                    );
                  },
                  childCount: levels.length,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LevelCard extends StatelessWidget {
  final String level;
  final String programName;
  final String programId;
  final String userId;

  const _LevelCard({
    required this.level,
    required this.programName,
    required this.programId,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16.0),
      elevation: 6,
      shadowColor: Colors.red.withOpacity(0.2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ModuleDetailScreen(
                levelName: level,
                programName: programName,
                programId: programId,
                userId: userId,
              ),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.red.shade900, Colors.red.shade700],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  (int.tryParse(level.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0).toString(),
                  style: GoogleFonts.montserrat(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      level,
                      style: GoogleFonts.montserrat(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      programName,
                      style: GoogleFonts.inter(fontSize: 14, color: Colors.white.withOpacity(0.8)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, color: Colors.white.withOpacity(0.8)),
            ],
          ),
        ),
      ),
    );
  }
}