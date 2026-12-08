import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

class AnalyticsService {
  static Future<void> _logEvent(String name) async {
    try {
      await FirebaseAnalytics.instance.logEvent(name: name);
    } catch (_) {
      debugPrint('Unable to record analytics event.');
    }
  }

  static Future<void> moodLogOpened() => _logEvent('mood_log_opened');

  static Future<void> moodLogged() => _logEvent('mood_logged');

  static Future<void> journalEditorOpened() =>
      _logEvent('journal_editor_opened');

  static Future<void> journalCreated() => _logEvent('journal_created');

  static Future<void> wellnessResourceOpened() =>
      _logEvent('wellness_resource_opened');
}
