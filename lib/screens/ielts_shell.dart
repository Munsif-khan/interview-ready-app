import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_strings.dart';
import 'ielts_hub_screen.dart';
import 'profile_screen.dart';

/// Main screen for accounts registered as IELTS: only the IELTS and Profile tabs.
/// (No job-interview setup, CV maker or job board.)
class IeltsShell extends StatefulWidget {
  const IeltsShell({super.key});

  @override
  State<IeltsShell> createState() => _IeltsShellState();
}

class _IeltsShellState extends State<IeltsShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          IeltsHubScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) {
          HapticFeedback.selectionClick();
          setState(() => _index = i);
        },
        items: [
          BottomNavigationBarItem(
              icon: const Icon(Icons.school), label: context.tr('IELTS')),
          BottomNavigationBarItem(
              icon: const Icon(Icons.person), label: context.tr('Profile')),
        ],
      ),
    );
  }
}
