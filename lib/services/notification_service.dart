// File: notification_service.dart
// Purpose: Schedules, changes and cancels local notifications for trip
// reminders, itinerary activity reminders and daily safety check-ins.
// Owner: Person 6 (M). Originally created by Firdous (Part 2).

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  // Each kind of notification uses its own ID range so they never clash:
  //   trip reminder      -> tripId
  //   activity reminder  -> 100000 + activityId
  //   safety check-in    -> 200000 + tripId
  static const int _activityIdOffset = 100000;
  static const int _checkInIdOffset = 200000;

  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
        'travelmate_trip_reminders',
        'Trip Reminders',
        channelDescription: 'Notifications for trips and safety check-ins',
        importance: Importance.high,
        priority: Priority.high,
      );

  static const NotificationDetails _notificationDetails = NotificationDetails(
    android: _androidDetails,
  );

  // Notifications only work on Android/iOS, not in Chrome.
  bool get isSupported => !kIsWeb;

  // Initialize notifications and the device time zone.
  Future<void> initialize() async {
    if (!isSupported) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const settings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(settings);

    tz.initializeTimeZones();

    final timezoneInfo = await FlutterTimezone.getLocalTimezone();

    tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));
  }

  // Request permission to display notifications (Android 13+ asks the user).
  Future<bool> requestPermission() async {
    if (!isSupported) return false;

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    return await android?.requestNotificationsPermission() ?? false;
  }

  // Show an immediate test trip notification.
  Future<void> showTripReminder({
    required String tripName,
    required String destination,
  }) async {
    if (!isSupported) return;

    await _plugin.show(
      100,
      'Your adventure awaits!',
      'Get ready for $tripName in $destination.',
      _notificationDetails,
    );
  }

  // ---------- trip reminders ----------

  // The reminder time is saved so the dashboard can show it after a restart.
  static String _tripReminderKey(int tripId) => 'trip_reminder_$tripId';

  // Schedule a notification for a selected trip date and time.
  // Scheduling again with the same trip replaces the old reminder.
  Future<void> scheduleTripReminder({
    required int tripId,
    required String tripName,
    required String destination,
    required DateTime reminderDate,
  }) async {
    if (!isSupported) return;

    if (!reminderDate.isAfter(DateTime.now())) {
      throw ArgumentError('Reminder must be scheduled in the future.');
    }

    await _plugin.zonedSchedule(
      tripId,
      'Your adventure awaits!',
      'Get ready for $tripName in $destination.',
      tz.TZDateTime.from(reminderDate, tz.local),
      _notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _tripReminderKey(tripId),
      reminderDate.toIso8601String(),
    );
  }

  // Returns when this trip's reminder will go off, or null if none is set
  // (or it already went off).
  Future<DateTime?> getTripReminder(int tripId) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_tripReminderKey(tripId));
    if (saved == null) return null;

    final time = DateTime.tryParse(saved);
    if (time == null || !time.isAfter(DateTime.now())) {
      await prefs.remove(_tripReminderKey(tripId));
      return null;
    }
    return time;
  }

  // Cancel a scheduled trip reminder.
  Future<void> cancelTripReminder(int tripId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tripReminderKey(tripId));

    if (!isSupported) return;
    await _plugin.cancel(tripId);
  }

  // ---------- itinerary activity reminders ----------

  // Remind the user shortly before an activity starts.
  Future<void> scheduleActivityReminder({
    required int activityId,
    required String title,
    required String location,
    required DateTime startsAt,
    Duration before = const Duration(minutes: 30),
  }) async {
    if (!isSupported) return;

    final remindAt = startsAt.subtract(before);
    if (!remindAt.isAfter(DateTime.now())) {
      throw ArgumentError('Activity reminder must be in the future.');
    }

    final where = location.trim().isEmpty ? '' : ' at ${location.trim()}';

    await _plugin.zonedSchedule(
      _activityIdOffset + activityId,
      'Coming up: $title',
      'Starts in ${before.inMinutes} minutes$where.',
      tz.TZDateTime.from(remindAt, tz.local),
      _notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  // Cancel an activity's reminder (when it's edited or deleted).
  Future<void> cancelActivityReminder(int activityId) async {
    if (!isSupported) return;
    await _plugin.cancel(_activityIdOffset + activityId);
  }

  // True if this activity currently has a reminder waiting to go off.
  Future<bool> hasActivityReminder(int activityId) async {
    if (!isSupported) return false;
    final pending = await _plugin.pendingNotificationRequests();
    return pending.any((n) => n.id == _activityIdOffset + activityId);
  }

  // ---------- safety check-ins ----------

  // Schedule a daily safety check-in reminder.
  Future<void> scheduleDailyCheckIn({
    required int tripId,
    required String tripName,
    required TimeOfDay time,
  }) async {
    if (!isSupported) return;

    final now = DateTime.now();

    var scheduled = DateTime(
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      _checkInIdOffset + tripId,
      'TravelMate Safety Check-in',
      'Remember to check in with your trusted contact for $tripName.',
      tz.TZDateTime.from(scheduled, tz.local),
      _notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  // Cancel a daily safety check-in reminder.
  Future<void> cancelDailyCheckIn(int tripId) async {
    if (!isSupported) return;
    await _plugin.cancel(_checkInIdOffset + tripId);
  }
}
