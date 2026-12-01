// File: trip_reminder_card.dart
// Purpose: Trip Dashboard card that lets the user set, change or turn off
// a notification reminding them before their trip starts.
// Owner: Person 6 (M).

import 'package:flutter/material.dart';

import '../../models/trip.dart';
import '../../services/notification_service.dart';

class TripReminderCard extends StatefulWidget {
  const TripReminderCard({super.key, required this.trip});

  final Trip trip;

  @override
  State<TripReminderCard> createState() => _TripReminderCardState();
}

// The options shown in the bottom sheet.
enum _ReminderChoice { dayBefore, morningOf, custom, off }

class _TripReminderCardState extends State<TripReminderCard> {
  final NotificationService _notifications = NotificationService.instance;

  DateTime? _reminder; // when the reminder goes off, or null if none
  bool _loading = true;

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  void initState() {
    super.initState();
    _loadReminder();
  }

  // Read the saved reminder so the card shows it after a restart.
  Future<void> _loadReminder() async {
    final saved = await _notifications.getTripReminder(widget.trip.id);
    if (!mounted) return;
    setState(() {
      _reminder = saved;
      _loading = false;
    });
  }

  // e.g. "Apr 11, 9:00 AM"
  String _format(DateTime d) {
    final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    final period = d.hour < 12 ? 'AM' : 'PM';
    return '${_months[d.month - 1]} ${d.day}, $hour:$minute $period';
  }

  DateTime _atHour(DateTime day, int hour) =>
      DateTime(day.year, day.month, day.day, hour);

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  // ---------- actions ----------

  Future<void> _openOptions() async {
    if (!_notifications.isSupported) {
      _showSnackBar('Reminders only work on an Android phone or emulator.');
      return;
    }

    final now = DateTime.now();
    final start = widget.trip.startDate;
    final dayBefore = _atHour(start.subtract(const Duration(days: 1)), 9);
    final morningOf = _atHour(start, 8);

    final choice = await showModalBottomSheet<_ReminderChoice>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.today),
              title: const Text('1 day before'),
              subtitle: Text(_format(dayBefore)),
              enabled: dayBefore.isAfter(now),
              onTap: () =>
                  Navigator.pop(sheetContext, _ReminderChoice.dayBefore),
            ),
            ListTile(
              leading: const Icon(Icons.wb_sunny_outlined),
              title: const Text('Morning of the trip'),
              subtitle: Text(_format(morningOf)),
              enabled: morningOf.isAfter(now),
              onTap: () =>
                  Navigator.pop(sheetContext, _ReminderChoice.morningOf),
            ),
            ListTile(
              leading: const Icon(Icons.edit_calendar),
              title: const Text('Pick a date and time'),
              onTap: () => Navigator.pop(sheetContext, _ReminderChoice.custom),
            ),
            if (_reminder != null)
              ListTile(
                leading: const Icon(Icons.notifications_off_outlined),
                title: const Text('Turn off reminder'),
                onTap: () => Navigator.pop(sheetContext, _ReminderChoice.off),
              ),
          ],
        ),
      ),
    );

    if (choice == null) return; // closed without choosing

    if (choice == _ReminderChoice.off) {
      await _turnOff();
      return;
    }

    DateTime? when;
    switch (choice) {
      case _ReminderChoice.dayBefore:
        when = dayBefore;
      case _ReminderChoice.morningOf:
        when = morningOf;
      case _ReminderChoice.custom:
        when = await _pickDateTime();
      case _ReminderChoice.off:
        break;
    }

    if (when == null) return;
    await _schedule(when);
  }

  // Date picker, then time picker.
  Future<DateTime?> _pickDateTime() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = widget.trip.startDate;
    final end = widget.trip.endDate;

    final date = await showDatePicker(
      context: context,
      initialDate: start.isAfter(today) ? start : today,
      firstDate: today,
      lastDate: end.isAfter(today) ? end : today.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return null;

    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (time == null) return null;

    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _schedule(DateTime when) async {
    if (!when.isAfter(DateTime.now())) {
      _showSnackBar('Please pick a time in the future.');
      return;
    }

    final allowed = await _notifications.requestPermission();
    if (!allowed) {
      _showSnackBar(
        'Notifications are off. Allow them in your phone settings.',
      );
      return;
    }

    try {
      await _notifications.scheduleTripReminder(
        tripId: widget.trip.id,
        tripName: widget.trip.name,
        destination: widget.trip.destination,
        reminderDate: when,
      );
      if (!mounted) return;
      setState(() => _reminder = when);
      _showSnackBar('Reminder set for ${_format(when)}');
    } catch (error) {
      _showSnackBar('Could not set the reminder. Please try again.');
    }
  }

  Future<void> _turnOff() async {
    try {
      await _notifications.cancelTripReminder(widget.trip.id);
      if (!mounted) return;
      setState(() => _reminder = null);
      _showSnackBar('Trip reminder turned off');
    } catch (error) {
      _showSnackBar('Could not turn off the reminder.');
    }
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final String subtitle;
    if (_loading) {
      subtitle = 'Loading...';
    } else if (_reminder == null) {
      subtitle = 'No reminder set';
    } else {
      subtitle = 'On · ${_format(_reminder!)}';
    }

    return Card(
      child: ListTile(
        leading: Icon(
          _reminder == null
              ? Icons.notifications_none
              : Icons.notifications_active,
        ),
        title: const Text('Trip Reminder'),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: _loading ? null : _openOptions,
      ),
    );
  }
}
