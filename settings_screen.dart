// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  // Local state for notification toggles
  bool _pushNotifications = true;
  bool _sound = true;
  bool _vibration = true;

  @override
  void initState() {
    super.initState();
    _loadNotificationSettings();
  }

  // Load only notification settings locally, as theme/font are handled by Riverpod
  Future<void> _loadNotificationSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _pushNotifications = prefs.getBool('pushNotifications') ?? true;
      _sound = prefs.getBool('sound') ?? true;
      _vibration = prefs.getBool('vibration') ?? true;
    });
  }

  Future<void> _saveBool(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    // Get settings and the notifier from the provider
    final appSettings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final isDarkMode = appSettings.themeMode == ThemeMode.dark;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: Theme.of(context).primaryColor,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            pinned: true,
            expandedHeight: 120,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(left: 16, bottom: 16),
              title: Text(
                'Settings', 
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold) // Removed hardcoded color
              ),
              background: Container(
                alignment: Alignment.bottomLeft,
                padding: const EdgeInsets.only(left: 56, bottom: 30),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16.0),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildSectionHeader('Appearance'),
                _buildSettingsCard(
                  children: [
                    _buildSwitchTile(
                      icon: Icons.dark_mode_outlined,
                      title: 'Dark Mode',
                      subtitle: 'Switch to dark theme',
                      value: isDarkMode,
                      onChanged: (val) => settingsNotifier.toggleTheme(),
                    ),
                    _buildSliderTile(
                      icon: Icons.format_size,
                      title: 'Font Size',
                      subtitle: 'Adjust text size: ${appSettings.fontSize.toInt()}px',
                      value: appSettings.fontSize,
                      onChanged: (val) => settingsNotifier.setFontSize(val),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _buildSectionHeader('Notifications'),
                _buildSettingsCard(
                  children: [
                    _buildSwitchTile(
                      icon: Icons.notifications_active_outlined,
                      title: 'Push Notifications',
                      subtitle: 'Receive app notifications',
                      value: _pushNotifications,
                      onChanged: (val) {
                        setState(() => _pushNotifications = val);
                        _saveBool('pushNotifications', val);
                      },
                    ),
                    _buildSwitchTile(
                      icon: Icons.volume_up_outlined,
                      title: 'Sound',
                      subtitle: 'Play notification sounds',
                      value: _sound,
                      onChanged: (val) {
                        setState(() => _sound = val);
                        _saveBool('sound', val);
                      },
                    ),
                    _buildSwitchTile(
                      icon: Icons.vibration,
                      title: 'Vibration',
                      subtitle: 'Vibrate for notifications',
                      value: _vibration,
                      onChanged: (val) {
                        setState(() => _vibration = val);
                        _saveBool('vibration', val);
                      },
                    ),
                  ],
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0, left: 8.0, top: 8.0),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6),
        ),
      ),
    );
  }

  Widget _buildSettingsCard({required List<Widget> children}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Column(children: children),
      ),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Icon(icon, color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6)),
      title: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: GoogleFonts.poppins()),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildSliderTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required double value,
    required ValueChanged<double> onChanged,
  }) {
    return ListTile(
       contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Icon(icon, color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6)),
      title: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: GoogleFonts.poppins()),
      trailing: SizedBox(
        width: 150,
        child: Slider(
          value: value,
          min: 12.0,
          max: 24.0,
          divisions: 4,
          onChanged: onChanged,
        ),
      ),
    );
  }
}