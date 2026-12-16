import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which bottom-navigation tab is open in the JOB INTERVIEW section.
/// Stable ids: 0 Home, 1 Interview, 3 History, 4 Profile (id 2 was the old IELTS tab
/// and is no longer shown in the Job section).
final ValueNotifier<int> shellTab = ValueNotifier<int>(0);

/// Bumped every time new data is saved (interview finished, IELTS saved, profile changed).
/// Home and History listen to it and reload.
final ValueNotifier<int> dataVersion = ValueNotifier<int>(0);

void bumpData() => dataVersion.value++;

/// Goes back to the main shell and opens [tab].
void goToTab(BuildContext context, int tab) {
  Navigator.of(context).popUntil((r) => r.isFirst);
  shellTab.value = tab;
}

// ---------------------------------------------------------------------------
// Product sections (only matters for accounts that have BOTH products).
// ---------------------------------------------------------------------------

/// 'job' or 'ielts'. Job-only and IELTS-only accounts ignore this value.
final ValueNotifier<String> activeSection = ValueNotifier<String>('job');

const String _sectionPrefKey = 'active_section';

/// Loads the last used section (so a Both user returns where they left off).
Future<void> loadActiveSection() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(_sectionPrefKey);
    if (v == 'job' || v == 'ielts') activeSection.value = v!;
  } catch (_) {}
}

/// Switches between the Job Interview and IELTS products and remembers the choice.
Future<void> switchSection(BuildContext context, String section) async {
  if (section != 'job' && section != 'ielts') return;
  if (activeSection.value == section) return;
  // Close any screen opened on top of the current section first.
  Navigator.of(context).popUntil((r) => r.isFirst);
  activeSection.value = section;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sectionPrefKey, section);
  } catch (_) {}
}
