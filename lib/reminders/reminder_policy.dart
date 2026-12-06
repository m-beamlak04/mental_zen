import '../models/reminder.dart';
import '../models/notification_preferences.dart';

class ReminderDecision {
  final bool allowed;
  final String reason;

  const ReminderDecision({required this.allowed, required this.reason});
}

class ReminderPolicy {
  bool isWithinQuietHours(NotificationPreferences preferences, DateTime now) {
    if (!preferences.quietHoursEnabled) {
      return false;
    }

    final current = now.hour * 60 + now.minute;

    final start =
        preferences.quietStartHour * 60 + preferences.quietStartMinute;

    final end = preferences.quietEndHour * 60 + preferences.quietEndMinute;

    if (start == end) {
      return true;
    }

    if (start < end) {
      return current >= start && current < end;
    }

    return current >= start || current < end;
  }

  ReminderDecision evaluate({
    required Reminder reminder,
    required NotificationPreferences preferences,
    required DateTime now,
    required int sentToday,
  }) {
    if (!preferences.enabled) {
      return const ReminderDecision(
        allowed: false,
        reason: 'Notifications are disabled.',
      );
    }

    if (!reminder.enabled) {
      return const ReminderDecision(
        allowed: false,
        reason: 'This reminder is disabled.',
      );
    }

    if (now.hour != reminder.hour || now.minute != reminder.minute) {
      return const ReminderDecision(
        allowed: false,
        reason: 'It is not the scheduled reminder time.',
      );
    }

    if (isWithinQuietHours(preferences, now)) {
      return const ReminderDecision(
        allowed: false,
        reason: 'The reminder falls within quiet hours.',
      );
    }

    if (sentToday >= preferences.dailyLimit) {
      return const ReminderDecision(
        allowed: false,
        reason: 'The daily reminder limit has been reached.',
      );
    }

    return const ReminderDecision(
      allowed: true,
      reason: 'All reminder conditions have been met.',
    );
  }
}
