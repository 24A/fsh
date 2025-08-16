// lib/screens/main_navigation.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'home_screen.dart';
import 'modules_screen.dart';
import 'schedule_screen.dart';
import 'grade_predictor_screen.dart';
import '../widgets/custom_drawer.dart'; // Import your drawer

final mainNavigationProvider = StateProvider<int>((ref) => 0);

class MainNavigationScreen extends ConsumerWidget {
  const MainNavigationScreen({super.key});

  static const List<Widget> _widgetOptions = <Widget>[
    HomePageScreen(),
    ModuleScreen(),
    ScheduleScreen(),
    GradePredictorScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIndex = ref.watch(mainNavigationProvider);

    return Scaffold(
      body: _widgetOptions.elementAt(selectedIndex),
      // The endDrawer is now directly in the Scaffold
      endDrawer: const CustomDrawer(),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.book_outlined), activeIcon: Icon(Icons.book), label: 'Modules'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_month_outlined), activeIcon: Icon(Icons.calendar_month), label: 'Schedule'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart_outlined), activeIcon: Icon(Icons.bar_chart), label: 'Grades'),
        ],
        currentIndex: selectedIndex,
        selectedItemColor: Colors.red[800],
        unselectedItemColor: Colors.grey.shade600,
        type: BottomNavigationBarType.fixed,
        onTap: (index) => ref.read(mainNavigationProvider.notifier).state = index,
      ),
    );
  }
}
