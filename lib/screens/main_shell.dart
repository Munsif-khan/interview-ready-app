import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';
import '../providers/auth_provider.dart';
import '../utils/constants.dart';
import '../utils/permission_helper.dart';
import '../utils/shell_nav.dart';
import '../utils/theme.dart';
import 'choose_mode_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'ielts_hub_screen.dart';
import 'profile_screen.dart';

/// Bottom navigation shell: Home, Interview, IELTS, History, Profile.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    shellTab.value = 0;
    shellTab.addListener(_onTabChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _askNotificationOnce();
      _saveDeviceHash();
    });
  }

  @override
  void dispose() {
    shellTab.removeListener(_onTabChanged);
    super.dispose();
  }

  void _onTabChanged() {
    if (mounted && _index != shellTab.value) setState(() => _index = shellTab.value);
  }

  /// Friendly explanation first, system permission second (asked only once).
  Future<void> _askNotificationOnce() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('notif_asked') ?? false) return;
      await prefs.setBool('notif_asked', true);
      if (!mounted) return;
      await PermissionHelper.ensureNotifications(context);
    } catch (_) {}
  }

  /// Stores a one-way device hash used by the referral anti-fraud check.
  Future<void> _saveDeviceHash() async {
    try {
      final auth = context.read<AuthProvider>();
      final prefs = await SharedPreferences.getInstance();
      String raw;
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        final info = await DeviceInfoPlugin().iosInfo;
        raw = info.identifierForVendor ?? '';
      } else {
        raw = prefs.getString('install_id') ?? '';
        if (raw.isEmpty) {
          raw = '${DateTime.now().microsecondsSinceEpoch}-${auth.uid.hashCode}';
          await prefs.setString('install_id', raw);
        }
      }
      if (raw.isEmpty) return;
      final hash = sha256.convert(raw.codeUnits).toString();
      await auth.db.updateUser(auth.uid, {'deviceHash': hash});
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    // The IELTS tab exists only for IELTS or Both accounts. Job-only accounts never see it.
    final showIelts = context.watch<AuthProvider>().hasIelts;
    final pages = <Widget>[
      const HomeScreen(),
      const ChooseModeScreen(),
      showIelts ? const IeltsHubScreen() : const SizedBox.shrink(),
      const HistoryScreen(),
      const ProfileScreen(),
    ];
    // Page numbers stay the same (0 Home, 1 Interview, 2 IELTS, 3 History, 4 Profile)
    // so other screens that jump to a tab keep working; only the visible buttons change.
    final visible = <int>[0, 1, if (showIelts) 2, 3, 4];
    final navIndex = visible.contains(_index) ? visible.indexOf(_index) : 0;
    final navItems = <int, BottomNavigationBarItem>{
      0: BottomNavigationBarItem(icon: const Icon(Icons.home), label: context.tr('Home')),
      1: BottomNavigationBarItem(icon: const Icon(Icons.mic), label: context.tr('Interview')),
      2: BottomNavigationBarItem(icon: const Icon(Icons.school), label: context.tr('IELTS')),
      3: BottomNavigationBarItem(
          icon: const Icon(Icons.bar_chart), label: context.tr('History')),
      4: BottomNavigationBarItem(icon: const Icon(Icons.person), label: context.tr('Profile')),
    };

    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) shellTab.value = 0;
      },
      child: Scaffold(
        body: IndexedStack(index: _index, children: pages),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: dark ? AppColors.darkCard : Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.o(dark ? 0.35 : 0.08),
                blurRadius: 12,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 65,
              child: BottomNavigationBar(
                currentIndex: navIndex,
                elevation: 0,
                backgroundColor: Colors.transparent,
                selectedFontSize: 12,
                unselectedFontSize: 11,
                onTap: (i) {
                  HapticFeedback.selectionClick();
                  shellTab.value = visible[i];
                },
                items: [for (final p in visible) navItems[p]!],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
