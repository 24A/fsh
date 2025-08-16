// lib/services/firestore_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  static final _firestore = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  /// Fetches a user document from the 'users' collection using their UID.
  static Future<Map<String, dynamic>?> getUser(String uid) async {
    try {
      final docSnapshot = await _firestore.collection('users').doc(uid).get();
      if (docSnapshot.exists) {
        return docSnapshot.data();
      }
      return null;
    } catch (e) {
      print('Error getting user data: $e');
      return null;
    }
  }

  /// Creates a new user document in Firestore.
  static Future<void> createUserDocument({
    required String uid,
    required String email,
    String? displayName,
  }) async {
    try {
      await _firestore.collection('users').doc(uid).set({
        'id': uid,
        'email': email,
        'displayName': displayName ?? email.split('@')[0],
        'programName': '',
        'programId': '',
        'studentId': 'Not Provided',
        'role': 'student',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error creating user document: $e');
    }
  }

  /// Updates the display name and program name for a given user.
  static Future<void> updateUserProfile(
      {required String userId,
      required String displayName,
      required String programName}) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'displayName': displayName,
        'programName': programName,
      });
    } catch (e) {
      throw Exception('Could not update profile.');
    }
  }
  
  /// Updates the user's selected program in their document.
  static Future<void> updateUserProgram(String userId, String programId, String programName) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'programId': programId,
        'programName': programName,
      });
    } catch (e) {
      throw Exception('Could not save program selection.');
    }
  }

  /// Fetches the 6 most recently uploaded files for a given user.
  static Stream<QuerySnapshot> getRecentFiles(String userId) {
    return _firestore
        .collection('uploadedFiles')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .limit(6)
        .snapshots();
  }

  /// Fetches upcoming events for the next 7 days for a given user.
  static Stream<QuerySnapshot> getUpcomingEvents(String userId) {
    final now = DateTime.now();
    final weekFromNow = now.add(const Duration(days: 7));

    return _firestore
        .collection('users')
        .doc(userId)
        .collection('events')
        
        .where('eventTime', isGreaterThanOrEqualTo: now)
        .where('eventTime', isLessThanOrEqualTo: weekFromNow)
        .orderBy('eventTime', descending: false)
        .snapshots();
  }

  // --- FIX APPLIED HERE: ADD THESE MISSING METHODS BACK ---
  
  /// ⚠️ INSECURE: Checks a plain-text password stored in Firestore.
  /// For a real app, use Firebase Auth's re-authentication flow.
  static Future<bool> verifyCurrentPassword(String userId, String currentPassword) async {
    try {
      // This is an insecure way to check passwords and is for demonstration only.
      // A secure implementation would require re-authenticating with Firebase Auth.
      final user = _auth.currentUser;
      if (user != null) {
        AuthCredential credential = EmailAuthProvider.credential(email: user.email!, password: currentPassword);
        await user.reauthenticateWithCredential(credential);
        return true;
      }
      return false;
    } catch (e) {
      print('Error verifying password: $e');
      return false;
    }
  }

  /// ⚠️ INSECURE: This method is a placeholder.
  /// For a real app, use `FirebaseAuth.instance.currentUser?.updatePassword()`.
  static Future<void> setUserPassword(String userId, String newPassword) async {
    try {
      await _auth.currentUser?.updatePassword(newPassword);
    } catch (e) {
      print('Error setting new password: $e');
      throw Exception('Could not set new password.');
    }
  }
  
  /// A simple check for password complexity.
  static bool isValidPassword(String password) {
    if (password.length < 8) return false;
    if (!password.contains(RegExp(r'[A-Z]'))) return false; // Must have one uppercase letter
    if (!password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) return false; // Must have one special character
    return true;
  }
}