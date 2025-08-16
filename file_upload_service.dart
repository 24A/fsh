// lib/services/file_upload_service.dart
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';

class FileUploadService {
  static final FirebaseStorage _storage = FirebaseStorage.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final ImagePicker _picker = ImagePicker();

  // ====== INTERNAL: Upload bytes to Storage + write Firestore metadata ======
  static Future<void> _uploadData({
    required Uint8List data,
    required String fileName,
    required String level,
    required String program,
    required String courseCode,
    required User user,
  }) async {
    final safeName = fileName.trim();
    final path = 'users/${user.uid}/$program/$level/$courseCode/$safeName';
    final contentType = lookupMimeType(safeName) ?? 'application/octet-stream';

    // 1) Upload to storage
    final ref = _storage.ref().child(path);
    final metadata = SettableMetadata(contentType: contentType);
    await ref.putData(data, metadata);

    // 2) Get URL
    final url = await ref.getDownloadURL();

    // 3) Write Firestore metadata (top-level collection used by your UI)
    await _firestore.collection('uploadedFiles').add({
      'userId': user.uid,
      'program': program,
      'level': level,
      'courseCode': courseCode,
      'fileName': safeName,
      'fileUrl': url,
      'filePath': path,
      'contentType': contentType,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  // ====== PUBLIC: Uploaders ======

  // File picker (any files, multi-select OK)
  static Future<void> pickAndUploadFiles({
    required String level,
    required String program,
    required String courseCode,
    required User user,
  }) async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: true, // ensures bytes are filled on web/mobile if possible
    );

    if (result == null) return;

    for (final f in result.files) {
      final bytes = await _getBytes(f);
      if (bytes == null) continue;

      await _uploadData(
        data: bytes,
        fileName: f.name,
        level: level,
        program: program,
        courseCode: courseCode,
        user: user,
      );
    }
  }

  // Gallery image
  static Future<void> pickImageFromGallery({
    required String level,
    required String program,
    required String courseCode,
    required User user,
  }) async {
    final x = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (x == null) return;
    final bytes = await x.readAsBytes();

    await _uploadData(
      data: bytes,
      fileName: x.name,
      level: level,
      program: program,
      courseCode: courseCode,
      user: user,
    );
  }

  // Camera photo
  static Future<void> takePhotoWithCamera({
    required String level,
    required String program,
    required String courseCode,
    required User user,
  }) async {
    final x = await _picker.pickImage(source: ImageSource.camera, imageQuality: 90);
    if (x == null) return;
    final bytes = await x.readAsBytes();

    await _uploadData(
      data: bytes,
      fileName: x.name,
      level: level,
      program: program,
      courseCode: courseCode,
      user: user,
    );
  }

  // ====== NOTES CRUD ======

  static Future<void> saveNote({
    required String userId,
    required String courseCode,
    required String title,
    required String content,
  }) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('notes')
        .add({
      'courseCode': courseCode,
      'title': title,
      'content': content,
      'lastUpdated': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> updateNote({
    required String userId,
    required String noteId,
    required String title,
    required String content,
  }) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('notes')
        .doc(noteId)
        .update({
      'title': title,
      'content': content,
      'lastUpdated': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> deleteNote(String userId, String noteId) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('notes')
        .doc(noteId)
        .delete();
  }

  // ====== Helpers ======
  static Future<Uint8List?> _getBytes(PlatformFile file) async {
    if (file.bytes != null) return file.bytes;
    if (file.path != null) return await File(file.path!).readAsBytes();
    return null;
  }
}
