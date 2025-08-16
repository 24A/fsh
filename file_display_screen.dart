// lib/screens/file_display_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../services/file_upload_service.dart';
import '../services/file_download_service.dart';
import 'notes_screen.dart';
import '../widgets/animated_fab.dart';

class FileDisplayScreen extends StatefulWidget {
  final String courseCode;
  final String courseName;
  final String userId;

  const FileDisplayScreen({
    super.key,
    required this.courseCode,
    required this.courseName,
    required this.userId,
  });

  @override
  State<FileDisplayScreen> createState() => _FileDisplayScreenState();
}

class _FileDisplayScreenState extends State<FileDisplayScreen> {
  bool _isFilesExpanded = true;
  bool _isNotesExpanded = true;

    Future<void> _handleUpload(Future<void> Function() uploadFn) async {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Starting upload...'), duration: Duration(days: 1)),
    );
    try {
      await uploadFn();
      if (!mounted) return;
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Upload successful!'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _showUploadOptions() {
    final user = FirebaseAuth.instance.currentUser!;
    showModalBottomSheet(
      context: context,
      builder: (bc) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _handleUpload(() => FileUploadService.pickImageFromGallery(
                        level: "N/A", program: widget.courseName,
                        courseCode: widget.courseCode, user: user,
                      ));
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Take Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _handleUpload(() => FileUploadService.takePhotoWithCamera(
                        level: "N/A", program: widget.courseName,
                        courseCode: widget.courseCode, user: user,
                      ));
                },
              ),
              ListTile(
                leading: const Icon(Icons.attach_file_outlined),
                title: const Text('Choose Files'),
                onTap: () {
                  Navigator.pop(context);
                  _handleUpload(() => FileUploadService.pickAndUploadFiles(
                        level: "N/A", program: widget.courseName,
                        courseCode: widget.courseCode, user: user,
                      ));
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _editNote(BuildContext context, DocumentSnapshot noteDoc) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NotesScreen(courseCode: widget.courseCode, userId: widget.userId, noteDoc: noteDoc)),
    );
  }

  Future<void> _createNote(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NotesScreen(courseCode: widget.courseCode, userId: widget.userId)),
    );
  }

  Future<void> _deleteNote(String noteId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Note?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok == true) {
      await FileUploadService.deleteNote(user.uid, noteId);
    }
  }


  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;
    return Scaffold(
      // Removed hardcoded background color
      appBar: AppBar(
        title: Text(widget.courseName, style: GoogleFonts.montserrat(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.red.shade700,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        children: [
          _SectionHeader(
            title: 'My Files',
            isExpanded: _isFilesExpanded,
            onTap: () => setState(() => _isFilesExpanded = !_isFilesExpanded),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) => SizeTransition(sizeFactor: animation, child: child),
            child: _isFilesExpanded
                ? Padding(
                    key: const ValueKey('files'),
                    padding: const EdgeInsets.only(top: 16.0),
                    child: _buildFilesGrid(),
                  )
                : const SizedBox.shrink(key: ValueKey('files_empty')),
          ),
          const SizedBox(height: 16),
          _SectionHeader(
            title: 'My Notes',
            isExpanded: _isNotesExpanded,
            onTap: () => setState(() => _isNotesExpanded = !_isNotesExpanded),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) => SizeTransition(sizeFactor: animation, child: child),
            child: _isNotesExpanded
                ? Padding(
                    key: const ValueKey('notes'),
                    padding: const EdgeInsets.only(top: 16.0),
                    child: _buildNotesGrid(user),
                  )
                : const SizedBox.shrink(key: ValueKey('notes_empty')),
          ),
        ],
      ),
      floatingActionButton: AnimatedFab(
        menuItems: [
          FabMenuItem(
            label: 'Upload File',
            icon: Icons.upload_file_outlined,
            onPressed: _showUploadOptions,
          ),
          FabMenuItem(
            label: 'New Note',
            icon: Icons.note_add_outlined,
            onPressed: () => _createNote(context),
          ),
        ],
      ),
    );
  }
  
  Widget _buildFilesGrid() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('uploadedFiles')
          .where('userId', isEqualTo: widget.userId)
          .where('courseCode', isEqualTo: widget.courseCode)
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snap.hasError) return Text('Error: ${snap.error}');
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(32.0), child: Text('No files yet.')));
        
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 0.85,
          ),
          itemCount: docs.length,
          itemBuilder: (context, i) => _FileCard(fileDoc: docs[i]),
        );
      },
    );
  }

  Widget _buildNotesGrid(User user) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users').doc(user.uid).collection('notes')
          .where('courseCode', isEqualTo: widget.courseCode)
          .orderBy('lastUpdated', descending: true)
          .snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snap.hasError) return Text('Error: ${snap.error}');
        final notes = snap.data?.docs ?? [];
        if (notes.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(32.0), child: Text('No notes yet.')));

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 0.85,
          ),
          itemCount: notes.length,
          itemBuilder: (context, i) => _NoteCard(
            noteDoc: notes[i],
            onEdit: () => _editNote(context, notes[i]),
            onDelete: () => _deleteNote(notes[i].id),
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final bool isExpanded;
  final VoidCallback onTap;

  const _SectionHeader({
    required this.title,
    required this.isExpanded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: GoogleFonts.montserrat(fontSize: 22, fontWeight: FontWeight.bold)),
            AnimatedRotation(
              turns: isExpanded ? 0 : -0.25,
              duration: const Duration(milliseconds: 200),
              child: const Icon(Icons.expand_more, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

class _FileCard extends StatefulWidget {
  final DocumentSnapshot fileDoc;
  const _FileCard({required this.fileDoc});

  @override
  State<_FileCard> createState() => _FileCardState();
}

class _FileCardState extends State<_FileCard> {
  bool _downloading = false;
  File? _localFile;

  Future<void> _openOrDownload() async {
    final d = widget.fileDoc.data() as Map<String, dynamic>;
    final fileName = (d['fileName'] ?? 'file').toString();
    _localFile = await FileDownloadService.getLocalFile(fileName);
    if (_localFile != null) { await FileDownloadService.openFile(_localFile!); return; }
    if (!mounted) return;
    setState(() => _downloading = true);
    final url = (d['fileUrl'] ?? '').toString();
    final file = await FileDownloadService.downloadFile(url, fileName);
    if (mounted) setState(() => _downloading = false);
    if (file == null && mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Download failed'), backgroundColor: Colors.red)); return; }
    if(file != null) await FileDownloadService.openFile(file);
  }

  Future<void> _renameFile() async {
    final d = widget.fileDoc.data() as Map<String, dynamic>;
    final currentName = (d['fileName'] ?? '').toString();
    final controller = TextEditingController(text: currentName);
    final newName = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(title: const Text('Rename File'), content: TextField(controller: controller, autofocus: true), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Save'))]));
    if (newName == null || newName.isEmpty || newName == currentName) return;
    await widget.fileDoc.reference.update({'fileName': newName});
  }

  Future<void> _deleteFile() async {
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(title: const Text('Delete File?'), content: const Text('This will permanently delete the file.'), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red)))]));
    if (ok != true) return;
    final d = widget.fileDoc.data() as Map<String, dynamic>;
    final filePath = (d['filePath'] ?? '').toString();
    try { if (filePath.isNotEmpty) await FirebaseStorage.instance.ref().child(filePath).delete(); } catch (_) {}
    await widget.fileDoc.reference.delete();
  }


  @override
  Widget build(BuildContext context) {
    final d = widget.fileDoc.data() as Map<String, dynamic>;
    final fileName = (d['fileName'] ?? 'Untitled File').toString();
    final uploaded = (d['timestamp'] as Timestamp?)?.toDate();
    final uploadedStr = uploaded == null ? '' : DateFormat('MMM d, yyyy').format(uploaded);

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 5,
      shadowColor: Colors.red.withOpacity(0.3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: GestureDetector(
        onTap: _downloading ? null : _openOrDownload,
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.red.shade700,
              ),
            ),
            Positioned.fill(
              child: Icon(Icons.waves, size: 200, color: Colors.black.withOpacity(0.05)),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.15),
                        ),
                        child: const Icon(Icons.insert_drive_file, color: Colors.white, size: 24),
                      ),
                      Row(
                        children: [
                          IconButton(onPressed: _renameFile, icon: const Icon(Icons.edit_outlined), color: Colors.white, iconSize: 20, visualDensity: VisualDensity.compact, tooltip: 'Rename'),
                          IconButton(onPressed: _deleteFile, icon: const Icon(Icons.delete_outline), color: Colors.white, iconSize: 20, visualDensity: VisualDensity.compact, tooltip: 'Delete'),
                        ],
                      )
                    ],
                  ),
                  const Spacer(),
                  Text(
                    fileName,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.montserrat(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                   const SizedBox(height: 4),
                  Text(
                    uploadedStr,
                    style: GoogleFonts.inter(color: Colors.white.withOpacity(0.8), fontSize: 13),
                  ),
                ],
              ),
            ),
            if (_downloading)
              Container(
                color: Colors.black.withOpacity(0.5),
                child: const Center(child: CircularProgressIndicator(color: Colors.white)),
              ),
          ],
        ),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  final DocumentSnapshot noteDoc;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const _NoteCard({required this.noteDoc, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final d = noteDoc.data() as Map<String, dynamic>;
    final title = (d['title'] ?? 'Untitled Note').toString();
    final ts = (d['lastUpdated'] as Timestamp?)?.toDate();
    final dateStr = ts == null ? '' : DateFormat('MMM d, yyyy').format(ts);
    
    // Using theme-aware colors for the card background and text
    final cardColor = Theme.of(context).colorScheme.surfaceVariant;
    final textColor = Theme.of(context).colorScheme.onSurfaceVariant;
    
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 5,
      color: cardColor, // Use theme color
      shadowColor: cardColor.withOpacity(0.3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: GestureDetector(
        onTap: onEdit,
        child: Stack(
          children: [
             Positioned.fill(
              child: Icon(Icons.waves, size: 200, color: textColor.withOpacity(0.05)),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: textColor.withOpacity(0.15),
                        ),
                        child: Icon(Icons.note_alt, color: textColor, size: 24),
                      ),
                      Row(
                        children: [
                          IconButton(onPressed: onEdit, icon: const Icon(Icons.edit_outlined), color: textColor, iconSize: 20, visualDensity: VisualDensity.compact, tooltip: 'Edit'),
                          IconButton(onPressed: onDelete, icon: const Icon(Icons.delete_outline), color: textColor, iconSize: 20, visualDensity: VisualDensity.compact, tooltip: 'Delete'),
                        ],
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.montserrat(color: textColor, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    dateStr,
                    style: GoogleFonts.inter(color: textColor.withOpacity(0.8), fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}