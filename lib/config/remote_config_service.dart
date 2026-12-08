import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

class RemoteConfigService {
  static final FirebaseRemoteConfig _remoteConfig =
      FirebaseRemoteConfig.instance;

  static Future<void> initialize() async {
    try {
      await _remoteConfig.setDefaults({'reflection_ai_enabled': true});

      await _remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 5),
          minimumFetchInterval: const Duration(minutes: 1),
        ),
      );

      await _remoteConfig.fetchAndActivate();
    } catch (_) {
      debugPrint('Unable to fetch Remote Config settings.');
    }
  }

  static bool get reflectionAiEnabled =>
      _remoteConfig.getBool('reflection_ai_enabled');
}
