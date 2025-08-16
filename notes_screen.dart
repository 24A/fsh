// lib/screens/notes_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/file_upload_service.dart';

class NotesScreen extends StatefulWidget {
  final String courseCode;
  final String userId;
  final DocumentSnapshot? noteDoc; // null => creating; not null => editing

  const NotesScreen({
    super.key,
    required this.courseCode,
    required this.userId,
    this.noteDoc,
  });

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.noteDoc != null) {
      final d = widget.noteDoc!.data() as Map<String, dynamic>;
      _titleController.text = (d['title'] ?? '').toString();
      _contentController.text = (d['content'] ?? '').toString();
    }
  }

  Future<void> _saveNote() async {
    // Ask for title if empty
    String title = _titleController.text.trim();
    if (title.isEmpty) {
      final controller = TextEditingController();
      final result = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Save Note'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Enter note title'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Save')),
          ],
        ),
      );
      if (result == null || result.isEmpty) return;
      title = result;
      _titleController.text = title;
    }

    final content = _contentController.text.trim();
    setState(() => _isSaving = true);

    try {
      if (widget.noteDoc == null) {
        await FileUploadService.saveNote(
          userId: widget.userId,
          courseCode: widget.courseCode,
          title: title,
          content: content,
        );
      } else {
        await FileUploadService.updateNote(
          userId: widget.userId,
          noteId: widget.noteDoc!.id,
          title: title,
          content: content,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Note saved'), backgroundColor: Colors.green),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.noteDoc != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Edit Note' : 'New Note'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _titleController,
              maxLines: 1,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TextField(
                controller: _contentController,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                decoration: const InputDecoration(
                  labelText: 'Content',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveNote,
                icon: _isSaving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save),
                label: Text(_isSaving ? 'Saving...' : 'Save Note'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
