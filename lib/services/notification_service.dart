import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/interview_profile.dart';
import 'firestore_service.dart';

/// Called by Firebase when a push arrives while the app is closed.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // The system shows the notification by itself. Nothing else to do here.
}

/// Local scheduled reminders (flutter_local_notifications) + server push (FCM).
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const int _dailyId = 1;
  static const int _dayBeforeId = 2;
  static const int _twoHoursId = 3;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _fcmListening = false;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'practice_reminders',
      'Practice reminders',
      channelDescription: 'Daily practice and interview reminders',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> init() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      final dynamic info = await FlutterTimezone.getLocalTimezone();
      final String name = info is String ? info : (info.identifier as String);
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ));
    _ready = true;
  }

  /// Asks the system for permission (call it only after our friendly dialog).
  Future<bool> requestPermission() async {
    await init();
    bool ok = true;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      ok = (await android.requestNotificationsPermission()) ?? true;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      ok = (await ios.requestPermissions(alert: true, badge: true, sound: true)) ?? false;
    }
    return ok;
  }

  tz.TZDateTime _next8pm({bool skipToday = false}) {
    final now = tz.TZDateTime.now(tz.local);
    var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, 20);
    if (skipToday || !t.isAfter(now)) t = t.add(const Duration(days: 1));
    return t;
  }

  Future<void> _schedule(int id, String title, String body, tz.TZDateTime when,
      {DateTimeComponents? repeat}) {
    return _plugin.zonedSchedule(
      id,
      title,
      body,
      when,
      _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: repeat,
    );
  }

  /// Daily 8 PM reminder. When [skipToday] is true (the user already practised)
  /// the first reminder is tomorrow.
  Future<void> scheduleDaily({bool skipToday = false}) async {
    await init();
    await _plugin.cancel(_dailyId);
    await _schedule(
      _dailyId,
      'Practice Time',
      'You have not practiced today. Practice 1 interview now?',
      _next8pm(skipToday: skipToday),
      repeat: DateTimeComponents.time,
    );
  }

  /// Call this after the user finishes an interview today.
  Future<void> markPracticedToday() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('notifications_on') ?? true) {
        await scheduleDaily(skipToday: true);
      }
    } catch (_) {}
  }

  /// Schedules every reminder for the saved interview profile.
  Future<void> scheduleForProfile(InterviewProfile p, {bool enabled = true}) async {
    await init();
    await cancelAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications_on', enabled);
    if (!enabled) return;

    await scheduleDaily();

    final when = p.interviewDateTime;
    final dayBefore = tz.TZDateTime.from(when.subtract(const Duration(days: 1)), tz.local);
    final twoHours = tz.TZDateTime.from(when.subtract(const Duration(hours: 2)), tz.local);
    final now = tz.TZDateTime.now(tz.local);

    if (dayBefore.isAfter(now)) {
      await _schedule(_dayBeforeId, 'Interview Tomorrow!',
          'Your ${p.jobCategory} interview at ${p.company} is tomorrow. Do one full mock interview today.',
          dayBefore);
    }
    if (twoHours.isAfter(now)) {
      await _schedule(_twoHoursId, 'Get Ready',
          'Your interview is in 2 hours. Be confident!', twoHours);
    }
  }

  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }

  /// Pending reminders (shown by the bell icon on Home).
  Future<List<PendingNotificationRequest>> pending() async {
    await init();
    return _plugin.pendingNotificationRequests();
  }

  // ---------------- FCM (server push) ----------------
  static String topicFor(String category) {
    final slug = category.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    return 'jobs_${slug.replaceAll(RegExp(r'^_+|_+$'), '')}';
  }

  /// Saves the FCM token and subscribes to the "new jobs" topic of the user's job.
  Future<void> initFcm({
    required String uid,
    required FirestoreService db,
    String? jobCategory,
    bool enabled = true,
  }) async {
    try {
      final messaging = FirebaseMessaging.instance;
      final prefs = await SharedPreferences.getInstance();

      if (!enabled) {
        final old = prefs.getString('jobs_topic');
        if (old != null) await messaging.unsubscribeFromTopic(old);
        await prefs.remove('jobs_topic');
        return;
      }

      final token = await messaging.getToken();
      if (token != null) await db.updateUser(uid, {'fcmToken': token});

      if (!_fcmListening) {
        _fcmListening = true;
        messaging.onTokenRefresh.listen((t) {
          db.updateUser(uid, {'fcmToken': t}).catchError((_) {});
        });
        // Show push messages while the app is open.
        FirebaseMessaging.onMessage.listen((m) async {
          final n = m.notification;
          if (n == null) return;
          await init();
          await _plugin.show(
              DateTime.now().millisecondsSinceEpoch ~/ 1000 % 100000 + 100,
              n.title, n.body, _details);
        });
      }

      if (jobCategory != null && jobCategory.isNotEmpty) {
        final topic = topicFor(jobCategory);
        final old = prefs.getString('jobs_topic');
        if (old != null && old != topic) await messaging.unsubscribeFromTopic(old);
        await messaging.subscribeToTopic(topic);
        await messaging.subscribeToTopic('all_users');
        await prefs.setString('jobs_topic', topic);
      }
    } catch (e) {
      debugPrint('FCM setup skipped: $e');
    }
  }
}
