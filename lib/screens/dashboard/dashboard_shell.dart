import 'package:flutter/material.dart';
import '../../theme/repixel_theme.dart';
import 'denoise_tab_screen.dart';
import 'experiment_tab_screen.dart';
import 'history_tab_screen.dart';
import 'home_tab_screen.dart';
import 'profile_tab_screen.dart';

class DashboardShell extends StatefulWidget {
  const DashboardShell({super.key});

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  int _currentIndex = 0;

  static const List<String> _titles = [
    'Home',
    'Denoise',
    'Experiment',
    'History',
    'Profile',
  ];

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      HomeTabScreen(
        onJumpToDenoise: () => setState(() => _currentIndex = 1),
        onJumpToHistory: () => setState(() => _currentIndex = 3),
        onJumpToProfile: () => setState(() => _currentIndex = 4),
      ),
      const DenoiseTabScreen(),
      const ExperimentTabScreen(),
      const HistoryTabScreen(),
      const ProfileTabScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: RePixelTheme.darkTaupe,
        foregroundColor: RePixelTheme.offWhite,
        centerTitle: true,
        title: Text(_titles[_currentIndex]),
      ),
      body: Container(
        color: RePixelTheme.dashboardBodyTint,
        child: IndexedStack(
          index: _currentIndex,
          children: screens,
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        backgroundColor: RePixelTheme.darkTaupe,
        selectedItemColor: RePixelTheme.charcoalBackground,
        unselectedItemColor: RePixelTheme.silverGray,
        onTap: (idx) => setState(() => _currentIndex = idx),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.auto_fix_high), label: 'Denoise'),
          BottomNavigationBarItem(icon: Icon(Icons.science_rounded), label: 'Experiment'),
          BottomNavigationBarItem(icon: Icon(Icons.history_rounded), label: 'History'),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}
