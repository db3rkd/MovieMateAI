import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:flutter_timezone/flutter_timezone.dart';

class NotificationService {
  // Singleton pattern
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;

    // 1. Initialize Timezone Database
    tz_data.initializeTimeZones();
    // Force UTC to prevent "tz.local not configured" crashes on some emulators
    tz.setLocalLocation(tz.getLocation('UTC'));

    // 2. Get Local Timezone
    try {
      final String timeZoneName =
          (await FlutterTimezone.getLocalTimezone()).identifier;
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (e) {
      print("Could not get local timezone: $e");
      tz.setLocalLocation(tz.UTC);
    }

    // 3. Android Settings - FORCE DEFAULT ICON
    // Using '@mipmap/ic_launcher' is the safest bet for Flutter apps
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // 4. iOS Settings
    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsDarwin,
        );

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse details) {
        print("DEBUG: Notification tapped! Payload: ${details.payload}");
      },
    );

    // 5. Create Notification Channel (V2)
    await _createNotificationChannel();

    // 6. Request Permissions & Debug Log
    await requestPermissions();

    _isInitialized = true;
    print("NotificationService initialized (V2).");
  }

  Future<void> _createNotificationChannel() async {
    if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          flutterLocalNotificationsPlugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();

      // Create NEW Channel V2 to force update
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'movie_reminders_v2', // NEW ID
        'Movie Release Reminders', // NEW NAME
        description: 'Notifications for upcoming movie and TV premieres.',
        importance: Importance.max, // High Importance
        playSound: true,
        enableVibration: true,
      );

      await androidImplementation?.createNotificationChannel(channel);
    }
  }

  Future<void> requestPermissions() async {
    if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          flutterLocalNotificationsPlugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();

      print("DEBUG: Resolving Android Implementation: $androidImplementation");

      final bool? granted = await androidImplementation
          ?.requestNotificationsPermission();
      print("DEBUG: Android Notifications Permission Granted: $granted");
    } else if (Platform.isIOS) {
      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    }
  }

  Future<bool> checkAndRequestPermissions() async {
    // Just re-use the request method which handles checks implicitly on newer Android
    await requestPermissions();
    return true; // Assume true or handled by OS dialog
  }

  Future<void> scheduleReleaseNotification({
    required int id,
    required String title,
    required String body,
    required String releaseDate,
    bool isTestMode = false,
  }) async {
    try {
      await checkAndRequestPermissions();

      final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
      tz.TZDateTime scheduledDate;

      if (isTestMode) {
        // Test Mode: Schedule 5 seconds from now (for demos)
        scheduledDate = now.add(const Duration(seconds: 5));
      } else {
        // Production: Parse string and schedule for 9:00 AM on release date
        final DateTime parsedDate = DateTime.parse(releaseDate);
        scheduledDate = tz.TZDateTime(
          tz.local,
          parsedDate.year,
          parsedDate.month,
          parsedDate.day,
          9, // 9:00 AM
        );

        if (scheduledDate.isBefore(now)) {
          print("Cannot schedule for past: $scheduledDate (Now: $now)");
          return;
        }
      }

      print("🕒 Scheduling for: $scheduledDate (Now is: $now)");

      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
            'movie_reminders_v2',
            'Movie Release Reminders',
            channelDescription:
                'Notifications for upcoming movie and TV premieres.',
            importance: Importance.max,
            priority: Priority.high,
            ticker: 'ticker',
            icon: '@mipmap/ic_launcher',
            playSound: true,
            enableVibration: true,
            visibility: NotificationVisibility.public,
          );

      const NotificationDetails notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      );

      await flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        notificationDetails,
        // ignore: deprecated_member_use
        androidAllowWhileIdle: true,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'movie_id_$id',
      );

      print(
        "Notification scheduled (V2) (Test: $isTestMode): ID=$id, Time=$scheduledDate",
      );
    } catch (e) {
      print("ERROR Scheduling: $e");
    }
  }

  Future<void> cancelNotification(int id) async {
    await flutterLocalNotificationsPlugin.cancel(id);
    print("Notification cancelled: ID=$id");
  }

  Future<bool> isNotificationScheduled(int id) async {
    final List<PendingNotificationRequest> pendingNotificationRequests =
        await flutterLocalNotificationsPlugin.pendingNotificationRequests();
    return pendingNotificationRequests.any((n) => n.id == id);
  }
}
