import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/models/reminder.dart';
import 'package:mental_zen/models/notification_preferences.dart';
import 'package:mental_zen/reminders/reminder_policy.dart';

void main() {
  final policy = ReminderPolicy();

  const preferences = NotificationPreferences(enabled: true);

  Reminder createReminder({
    int hour = 20,
    int minute = 0,
    bool enabled = true,
  }) {
    return Reminder(
      id: 'mood',
      type: 'mood',
      hour: hour,
      minute: minute,
      enabled: enabled,
      updatedAt: DateTime(2026, 12, 6),
    );
  }

  ReminderDecision evaluate({
    int hour = 20,
    int minute = 0,
    bool reminderEnabled = true,
    NotificationPreferences settings = preferences,
    int sentToday = 0,
    int? scheduledHour,
  }) {
    return policy.evaluate(
      reminder: createReminder(
        hour: scheduledHour ?? hour,
        minute: minute,
        enabled: reminderEnabled,
      ),
      preferences: settings,
      now: DateTime(2026, 12, 6, hour, minute),
      sentToday: sentToday,
    );
  }

  group('Reminder policy', () {
    test('Allows a valid scheduled reminder', () {
      expect(evaluate().allowed, isTrue);
    });

    test('Blocks when notifications are disabled', () {
      final result = evaluate(settings: preferences.copyWith(enabled: false));

      expect(result.allowed, isFalse);
      expect(result.reason, 'Notifications are disabled.');
    });

    test('Blocks an individually disabled reminder', () {
      final result = evaluate(reminderEnabled: false);

      expect(result.allowed, isFalse);
      expect(result.reason, 'This reminder is disabled.');
    });

    test('Blocks reminders outside the scheduled time', () {
      final result = evaluate(scheduledHour: 21);

      expect(result.allowed, isFalse);
      expect(result.reason, 'It is not the scheduled reminder time.');
    });

    test('Blocks reminders during same-day quiet hours', () {
      final result = evaluate(
        hour: 14,
        settings: preferences.copyWith(quietStartHour: 13, quietEndHour: 16),
      );

      expect(result.allowed, isFalse);
    });

    test('Blocks overnight reminders before midnight', () {
      final result = evaluate(hour: 23);

      expect(result.allowed, isFalse);
      expect(result.reason, 'The reminder falls within quiet hours.');
    });

    test('Blocks overnight reminders after midnight', () {
      expect(evaluate(hour: 3).allowed, isFalse);
    });

    test('Blocks at the exact quiet hours start time', () {
      expect(evaluate(hour: 22).allowed, isFalse);
    });

    test('Allows at the exact quiet hours end time', () {
      expect(evaluate(hour: 8).allowed, isTrue);
    });

    test('Allows when quiet hours are disabled', () {
      final result = evaluate(
        hour: 23,
        settings: preferences.copyWith(quietHoursEnabled: false),
      );

      expect(result.allowed, isTrue);
    });

    test('Allows reminders below the daily limit', () {
      expect(evaluate(sentToday: 1).allowed, isTrue);
    });

    test('Blocks reminders when daily limit is reached', () {
      final result = evaluate(sentToday: 2);

      expect(result.allowed, isFalse);
      expect(result.reason, 'The daily reminder limit has been reached.');
    });

    test('Respects a reduced daily reminder limit', () {
      final result = evaluate(
        sentToday: 1,
        settings: preferences.copyWith(dailyLimit: 1),
      );

      expect(result.allowed, isFalse);
    });
  });
}
