import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  final String email;
  String displayName;
  String programName;
  String? profileImageUrl;
  String role;  // Changed to non-final to allow role updates
  final String? studentId;
  final bool isEmailVerified;
  final DateTime createdAt;
  DateTime lastLoginAt;
  bool isAdmin;  // New field for admin status
  String? employeeId;  // New field for professors

  static const String ROLE_ADMIN = 'admin';
  static const String ROLE_PROFESSOR = 'professor';
  static const String ROLE_STUDENT = 'student';

  UserModel({
    required this.id,
    required this.email,
    required this.displayName,
    required this.programName,
    this.profileImageUrl,
    required this.role,
    this.studentId,
    required this.isEmailVerified,
    required this.createdAt,
    required this.lastLoginAt,
    this.isAdmin = false,
    this.employeeId,
  });

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'displayName': displayName,
      'programName': programName,
      'profileImageUrl': profileImageUrl,
      'role': role,
      'studentId': studentId,
      'employeeId': employeeId,
      'isEmailVerified': isEmailVerified,
      'createdAt': createdAt,
      'lastLoginAt': lastLoginAt,
      'isAdmin': isAdmin,
    };
  }

  factory UserModel.fromMap(String id, Map<String, dynamic> map) {
    return UserModel(
      id: id,
      email: map['email'] ?? '',
      displayName: map['displayName'] ?? '',
      programName: map['programName'] ?? '',
      profileImageUrl: map['profileImageUrl'],
      role: map['role'] ?? ROLE_STUDENT,
      studentId: map['studentId'],
      employeeId: map['employeeId'],
      isEmailVerified: map['isEmailVerified'] ?? false,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastLoginAt: (map['lastLoginAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isAdmin: map['isAdmin'] ?? false,
    );
  }

  UserModel copyWith({
    String? displayName,
    String? programName,
    String? profileImageUrl,
    String? role,
    bool? isAdmin,
  }) {
    return UserModel(
      id: id,
      email: email,
      displayName: displayName ?? this.displayName,
      programName: programName ?? this.programName,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      role: role ?? this.role,
      studentId: studentId,
      employeeId: employeeId,
      isEmailVerified: isEmailVerified,
      createdAt: createdAt,
      lastLoginAt: lastLoginAt,
      isAdmin: isAdmin ?? this.isAdmin,
    );
  }

  // Helper methods for role checking
  bool get isProfessor => role == ROLE_PROFESSOR;
  bool get isStudent => role == ROLE_STUDENT;
  bool get isAdminUser => isAdmin || role == ROLE_ADMIN;

  // Email domain validation
  static bool isValidStudentEmail(String email) => 
      email.toLowerCase().endsWith('@fanshaweonline.ca');
  
  static bool isValidProfessorEmail(String email) => 
      email.toLowerCase().endsWith('@fanshawec.ca');

  static String getRoleFromEmail(String email) {
    if (isValidProfessorEmail(email)) return ROLE_PROFESSOR;
    if (isValidStudentEmail(email)) return ROLE_STUDENT;
    throw Exception('Invalid email domain');
  }
}
