// lib/screens/all_courses_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/firestore_service.dart';
import 'file_display_screen.dart';

class AllCoursesScreen extends StatefulWidget {
  const AllCoursesScreen({super.key});

  @override
  State<AllCoursesScreen> createState() => _AllCoursesScreenState();
}

class _AllCoursesScreenState extends State<AllCoursesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text("User not found.")));
    }

    return Scaffold(
      // Removed hardcoded background color to use the theme's default
      appBar: AppBar(
        title: Text('All Recent Courses', style: GoogleFonts.montserrat(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.red.shade700,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search courses...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0), borderSide: BorderSide.none),
                filled: true,
                // The fillColor will now be determined by the app's theme
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirestoreService.getRecentFiles(user.uid),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                final Map<String, Map<String, dynamic>> recentCourses = {};
                for (var doc in snapshot.data!.docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final courseCode = data['courseCode'];
                  if (courseCode != null && !recentCourses.containsKey(courseCode)) {
                    recentCourses[courseCode] = data;
                  }
                }
                
                final filteredCourses = recentCourses.values.where((courseData) {
                  final courseName = (courseData['courseCode'] ?? '').toString().toLowerCase();
                  final programName = (courseData['program'] ?? '').toString().toLowerCase();
                  return courseName.contains(_searchQuery.toLowerCase()) || programName.contains(_searchQuery.toLowerCase());
                }).toList();

                if (filteredCourses.isEmpty) {
                  return const Center(child: Text('No courses found.'));
                }

                return ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  itemCount: filteredCourses.length,
                  itemBuilder: (context, index) {
                    final courseData = filteredCourses[index];
                    return _CourseListItem(courseData: courseData);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CourseListItem extends StatelessWidget {
  final Map<String, dynamic> courseData;
  const _CourseListItem({required this.courseData});

  @override
  Widget build(BuildContext context) {
    final String courseCode = courseData['courseCode'] ?? 'N/A';
    final String programName = courseData['program'] ?? 'Unknown Program';
    final String userId = courseData['userId'] ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12.0),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        leading: Icon(Icons.folder_shared_outlined, color: Colors.red.shade700, size: 32),
        title: Text(courseCode, style: GoogleFonts.montserrat(fontWeight: FontWeight.bold)),
        subtitle: Text(programName, style: GoogleFonts.inter()),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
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
      ),
    );
  }
}