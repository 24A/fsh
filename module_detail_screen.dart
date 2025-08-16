// lib/screens/module_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/file_upload_service.dart';
import 'file_display_screen.dart';

class ModuleDetailScreen extends StatelessWidget {
  final String levelName;
  final String programName;
  final String programId;
  final String userId;

  const ModuleDetailScreen({
    super.key,
    required this.levelName,
    required this.programName,
    required this.programId,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text("User not found.")));

    return Scaffold(
      // Removed hardcoded background color
      appBar: AppBar(
        title: Text(programName, style: GoogleFonts.montserrat(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.red.shade700,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              levelName,
              // Removed hardcoded text color
              style: GoogleFonts.montserrat(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('courses').doc(programId).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || !snapshot.data!.exists) {
                  return const Center(child: Text('Program details not found.'));
                }

                final allCourses = List<Map<String, dynamic>>.from(snapshot.data!['courses']);
                final levelCourses = allCourses.where((course) => course['level'] == levelName).toList();

                if (levelCourses.isEmpty) {
                  return const Center(child: Text('No courses found for this level.'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  itemCount: levelCourses.length,
                  itemBuilder: (context, index) {
                    final course = levelCourses[index];
                    return _CourseCard(
                      course: course,
                      levelName: levelName,
                      programName: programName,
                      user: user,
                    );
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

class _CourseCard extends StatelessWidget {
  final Map<String, dynamic> course;
  final String levelName;
  final String programName;
  final User user;

  const _CourseCard({
    required this.course,
    required this.levelName,
    required this.programName,
    required this.user,
  });

  Future<void> _handleUpload(Future<void> Function() uploadFunction, BuildContext context) async {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Starting upload...'), duration: Duration(days: 1)));
    try {
      await uploadFunction();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Upload successful!'), backgroundColor: Colors.green));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed: ${e.toString()}'), backgroundColor: Colors.red));
    }
  }

  void _showUploadOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext bc) {
        return SafeArea(
          child: Wrap(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.of(context).pop();
                  _handleUpload(() => FileUploadService.pickImageFromGallery(level: levelName, program: programName, courseCode: course['code'], user: user), context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Take Photo'),
                onTap: () {
                  Navigator.of(context).pop();
                  _handleUpload(() => FileUploadService.takePhotoWithCamera(level: levelName, program: programName, courseCode: course['code'], user: user), context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.attach_file),
                title: const Text('Choose Files'),
                onTap: () {
                  Navigator.of(context).pop();
                  _handleUpload(() => FileUploadService.pickAndUploadFiles(level: levelName, program: programName, courseCode: course['code'], user: user), context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12.0),
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(course['code'] ?? 'No Code', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.red.shade700)),
            const SizedBox(height: 4),
            Text(course['name'] ?? 'Untitled Course', style: GoogleFonts.montserrat(fontSize: 18, fontWeight: FontWeight.w600)), // Removed hardcoded text color
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('uploadedFiles')
                      .where('userId', isEqualTo: user.uid)
                      .where('courseCode', isEqualTo: course['code'])
                      .snapshots(),
                  builder: (context, snapshot) {
                    final fileCount = snapshot.hasData ? snapshot.data!.docs.length : 0;
                    return InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => FileDisplayScreen(
                              courseCode: course['code'],
                              courseName: course['name'],
                              userId: user.uid,
                            ),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        // Using theme-aware colors for the container, icon, and text
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceVariant, 
                          borderRadius: BorderRadius.circular(20)
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.folder_copy_outlined, 
                              size: 18, 
                              color: Theme.of(context).colorScheme.onSurfaceVariant
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$fileCount Files', 
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600, 
                                color: Theme.of(context).colorScheme.onSurfaceVariant
                              )
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                ElevatedButton.icon(
                  onPressed: () => _showUploadOptions(context),
                  icon: const Icon(Icons.upload_file_outlined, size: 18),
                  label: const Text('Upload'),
                  style: ElevatedButton.styleFrom(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                )
              ],
            )
          ],
        ),
      ),
    );
  }
}