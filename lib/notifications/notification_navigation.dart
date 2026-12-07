import 'package:flutter/foundation.dart';

class NotificationNavigation {
  static final pendingReminder = ValueNotifier<String?>(null);

  static String? _userId;

  static void request(String? type, String userId) {
    if (type != 'mood' && type != 'journal') return;

    _userId = userId;
    pendingReminder.value = type;
  }

  static String? consume(String userId) {
    final type = _userId == userId ? pendingReminder.value : null;

    clear();

    return type;
  }

  static void clear() {
    _userId = null;
    pendingReminder.value = null;
  }
}
