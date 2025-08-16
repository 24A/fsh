// lib/screens/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../widgets/right_diagonal_clipper.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = FirebaseAuth.instance;
  UserModel? _currentUser;

  final _displayNameController = TextEditingController();
  final _programNameController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoadingUser = true;
  bool _isSaving = false;
  bool _isEditingProfile = false;
  bool _isChangingPassword = false;
  bool _obscureCurrentPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _programNameController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) {
      if (mounted) setState(() => _isLoadingUser = false);
      return;
    }

    try {
      var userData = await FirestoreService.getUser(firebaseUser.uid);
      if (userData != null && mounted) {
        setState(() {
          _currentUser = UserModel.fromMap(userData['id'], userData);
          _displayNameController.text = _currentUser!.displayName;
          _programNameController.text = _currentUser!.programName;
          _isLoadingUser = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingUser = false);
        _showErrorMessage('An error occurred: $e');
      }
    }
  }

  Future<void> _updateProfile() async {
    if (_currentUser == null) return;
    setState(() => _isSaving = true);

    try {
      await FirestoreService.updateUserProfile(
        userId: _currentUser!.id,
        displayName: _displayNameController.text.trim(),
        programName: _programNameController.text.trim(),
      );
      if (mounted) {
        await _auth.currentUser?.updateDisplayName(_displayNameController.text.trim());
        
        setState(() {
          _currentUser = _currentUser!.copyWith(
            displayName: _displayNameController.text.trim(),
            programName: _programNameController.text.trim(),
          );
          _isEditingProfile = false;
        });
        _showSuccessMessage('Profile updated successfully!');
      }
    } catch (e) {
      _showErrorMessage('Failed to update profile: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _changePassword() async {
     if (_newPasswordController.text != _confirmPasswordController.text) {
      _showErrorMessage('New passwords do not match.');
      return;
    }
    try {
      final cred = EmailAuthProvider.credential(email: _currentUser!.email, password: _currentPasswordController.text);
      await _auth.currentUser?.reauthenticateWithCredential(cred);
      
      await _auth.currentUser?.updatePassword(_newPasswordController.text);

      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      if(mounted) {
        setState(() => _isChangingPassword = false);
        _showSuccessMessage('Password changed successfully!');
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password') {
        _showErrorMessage('Your current password is incorrect.');
      } else {
        _showErrorMessage('Failed to change password: ${e.message}');
      }
    } catch(e) {
       _showErrorMessage('An unexpected error occurred.');
    }
  }

  void _showSuccessMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Colors.green,
    ));
  }

  void _showErrorMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Colors.red[800],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoadingUser
          ? const Center(child: CircularProgressIndicator())
          : _currentUser == null
              ? _buildErrorState()
              : _buildProfileView(),
    );
  }

  Widget _buildProfileView() {
    return Stack(
      children: [
        ClipPath(
          clipper: RightDiagonalClipper(),
          child: Container(
            height: MediaQuery.of(context).size.height * 0.5,
            color: Theme.of(context).primaryColor,
          ),
        ),
        SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24.0),
            children: [
              _buildProfileHeader(),
              const SizedBox(height: 20),
              _buildProfileForm(),
              const SizedBox(height: 20),
              _buildSecurityCard(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProfileHeader() {
    return Container(
      height: MediaQuery.of(context).size.height * 0.3,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 50,
            backgroundColor: Colors.white,
            child: Text(
              _currentUser!.displayName.isNotEmpty ? _currentUser!.displayName[0].toUpperCase() : 'U',
              style: GoogleFonts.poppins(fontSize: 40, color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _currentUser!.displayName,
            style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            _currentUser!.email,
            style: GoogleFonts.poppins(fontSize: 16, color: Colors.white.withOpacity(0.8)),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildProfileForm() {
    return Container(
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Profile Information', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
              IconButton(
                icon: Icon(_isEditingProfile ? Icons.close : Icons.edit, color: Theme.of(context).primaryColor),
                onPressed: () {
                  setState(() {
                    _isEditingProfile = !_isEditingProfile;
                    if (!_isEditingProfile) {
                      _displayNameController.text = _currentUser!.displayName;
                      _programNameController.text = _currentUser!.programName;
                    }
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildInfoField('Display Name', _displayNameController, isEditable: _isEditingProfile),
          const SizedBox(height: 16),
          _buildInfoField('Program Name', _programNameController, isEditable: _isEditingProfile),
          const SizedBox(height: 16),
          _buildReadOnlyField(Icons.badge, 'Student ID', _currentUser!.studentId ?? 'Not Provided'),
          const Divider(height: 32),
          _buildReadOnlyField(Icons.calendar_today, 'Member Since', DateFormat('MMMM d, yyyy').format(_auth.currentUser!.metadata.creationTime!)),
          if (_isEditingProfile) ...[
            const SizedBox(height: 24),
            Center(
              child: ElevatedButton(
                onPressed: _isSaving ? null : _updateProfile,
                child: _isSaving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Save Changes'),
              ),
            ),
          ]
        ],
      ),
    );
  }
  
  Widget _buildSecurityCard() {
    return Container(
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Security', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
                TextButton(
                  child: Text(_isChangingPassword ? 'Cancel' : 'Change Password'),
                  onPressed: () {
                    setState(() {
                      _isChangingPassword = !_isChangingPassword;
                      _currentPasswordController.clear();
                      _newPasswordController.clear();
                      _confirmPasswordController.clear();
                    });
                  },
                ),
              ],
            ),
            if (_isChangingPassword) ...[
              const SizedBox(height: 20),
              _buildPasswordField('Current Password', _currentPasswordController, _obscureCurrentPassword, () => setState(() => _obscureCurrentPassword = !_obscureCurrentPassword)),
              const SizedBox(height: 16),
              _buildPasswordField('New Password', _newPasswordController, _obscureNewPassword, () => setState(() => _obscureNewPassword = !_obscureNewPassword)),
              const SizedBox(height: 16),
              _buildPasswordField('Confirm New Password', _confirmPasswordController, _obscureConfirmPassword, () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword)),
              const SizedBox(height: 24),
              Center(
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _changePassword,
                  child: _isSaving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Update Password'),
                ),
              )
            ]
        ],
      ),
    );
  }

  Widget _buildInfoField(String label, TextEditingController controller, {required bool isEditable}) {
    return TextField(
      controller: controller,
      enabled: isEditable,
      style: GoogleFonts.poppins(),
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
        disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
      ),
    );
  }
  
  Widget _buildPasswordField(String label, TextEditingController controller, bool obscureText, VoidCallback onToggle) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        suffixIcon: IconButton(
          icon: Icon(obscureText ? Icons.visibility_off : Icons.visibility),
          onPressed: onToggle,
        ),
      ),
    );
  }

  Widget _buildReadOnlyField(IconData icon, String title, String subtitle) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: Theme.of(context).hintColor),
      title: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: GoogleFonts.poppins(color: Theme.of(context).textTheme.bodySmall?.color)),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: Colors.red[700], size: 60),
            const SizedBox(height: 16),
            Text(
              'Something Went Wrong',
              style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'We could not load your profile details. Please try logging out and signing back in.',
              style: GoogleFonts.poppins(fontSize: 16, color: Theme.of(context).hintColor),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}