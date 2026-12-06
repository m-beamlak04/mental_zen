import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationPreferences {
  final bool enabled;
  final bool quietHoursEnabled;
  final int quietStartHour;
  final int quietStartMinute;
  final int quietEndHour;
  final int quietEndMinute;
  final int dailyLimit;

  const NotificationPreferences({
    this.enabled = false,
    this.quietHoursEnabled = true,
    this.quietStartHour = 22,
    this.quietStartMinute = 0,
    this.quietEndHour = 8,
    this.quietEndMinute = 0,
    this.dailyLimit = 2,
  });

  factory NotificationPreferences.fromFirestore(Map<String, dynamic> data) {
    return NotificationPreferences(
      enabled: data['enabled'] as bool,
      quietHoursEnabled: data['quietHoursEnabled'] as bool,
      quietStartHour: data['quietStartHour'] as int,
      quietStartMinute: data['quietStartMinute'] as int,
      quietEndHour: data['quietEndHour'] as int,
      quietEndMinute: data['quietEndMinute'] as int,
      dailyLimit: data['dailyLimit'] as int,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'enabled': enabled,
      'quietHoursEnabled': quietHoursEnabled,
      'quietStartHour': quietStartHour,
      'quietStartMinute': quietStartMinute,
      'quietEndHour': quietEndHour,
      'quietEndMinute': quietEndMinute,
      'dailyLimit': dailyLimit,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  NotificationPreferences copyWith({
    bool? enabled,
    bool? quietHoursEnabled,
    int? quietStartHour,
    int? quietStartMinute,
    int? quietEndHour,
    int? quietEndMinute,
    int? dailyLimit,
  }) {
    return NotificationPreferences(
      enabled: enabled ?? this.enabled,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietStartHour: quietStartHour ?? this.quietStartHour,
      quietStartMinute: quietStartMinute ?? this.quietStartMinute,
      quietEndHour: quietEndHour ?? this.quietEndHour,
      quietEndMinute: quietEndMinute ?? this.quietEndMinute,
      dailyLimit: dailyLimit ?? this.dailyLimit,
    );
  }
}
