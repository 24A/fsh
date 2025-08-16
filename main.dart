// main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'screens/main_navigation.dart';
import 'services/notification_service.dart';
import 'theme.dart';
import 'dark_theme.dart';
import 'providers/settings_provider.dart';
import 'models/grade_model.dart';
import 'models/saved_calculation.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await Hive.initFlutter();
  Hive.registerAdapter(SavedCalculationAdapter());
  Hive.registerAdapter(AssignmentAdapter());
  await NotificationService().init();

  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appSettings = ref.watch(settingsProvider);

    return MaterialApp(
      title: 'Fanshawe Study Hub',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(appSettings.fontSize), 
      darkTheme: buildDarkTheme(appSettings.fontSize),
      themeMode: appSettings.themeMode,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.red));
        }

        if (snapshot.hasData) {
          final user = snapshot.data!;
          return FutureBuilder(
            future: Hive.openBox<SavedCalculation>('calculations_${user.uid}'),
            builder: (context, boxSnapshot) {
              if (boxSnapshot.connectionState == ConnectionState.done) {
                return const MainNavigationScreen();
              }
              return const Center(child: CircularProgressIndicator(color: Colors.red));
            },
          );
        }

        return const LoginScreen();
      },
    );
  }
}