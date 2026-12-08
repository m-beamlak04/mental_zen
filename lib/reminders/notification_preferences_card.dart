import 'package:flutter/material.dart';

import '../models/notification_preferences.dart';
import 'reminder_service.dart';
import '../notifications/notification_service.dart';

class NotificationPreferencesCard extends StatefulWidget {
  const NotificationPreferencesCard({super.key});

  @override
  State<NotificationPreferencesCard> createState() =>
      _NotificationPreferencesCardState();
}

class _NotificationPreferencesCardState
    extends State<NotificationPreferencesCard> {
  final ReminderService _reminderService = ReminderService();
  final NotificationService _notificationService = NotificationService();

  late Stream<NotificationPreferences> _preferencesStream;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _preferencesStream = _reminderService.watchNotificationPreferences();
  }

  void _refresh() {
    setState(() {
      _preferencesStream = _reminderService.watchNotificationPreferences();
    });
  }

  Future<void> _savePreferences(NotificationPreferences preferences) async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await _reminderService.saveNotificationPreferences(preferences);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification preferences saved.')),
      );
    } on ArgumentError catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message.toString())));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not save notification preferences. '
            'Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _toggleNotifications(
    NotificationPreferences preferences,
    bool enabled,
  ) async {
    if (_isSaving ||
        NotificationService.isSigningOut ||
        NotificationService.isUpdatingPreferences) {
      return;
    }

    NotificationService.isUpdatingPreferences = true;

    setState(() {
      _isSaving = true;
    });

    try {
      if (enabled) {
        final granted = await _notificationService.requestPermission();

        if (!mounted) return;

        if (!granted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Please allow notifications in your '
                'device settings to receive reminders.',
              ),
            ),
          );

          return;
        }

        final registered = await _notificationService.registerDevice();

        if (!registered) {
          throw StateError('Device registration failed.');
        }

        await _reminderService.saveNotificationPreferences(
          preferences.copyWith(enabled: true),
        );

        await _notificationService.subscribeToWellnessUpdates();
      } else {
        await _reminderService.saveNotificationPreferences(
          preferences.copyWith(enabled: false),
        );

        await _notificationService.unregisterDevice();
        await _notificationService.unsubscribeFromWellnessUpdates();
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            enabled ? 'Notifications enabled.' : 'Notifications disabled.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not finish updating notifications. '
            'Please try again.',
          ),
        ),
      );
    } finally {
      NotificationService.isUpdatingPreferences = false;

      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _pickQuietTime(
    NotificationPreferences preferences, {
    required bool isStart,
  }) async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: isStart ? preferences.quietStartHour : preferences.quietEndHour,
        minute: isStart
            ? preferences.quietStartMinute
            : preferences.quietEndMinute,
      ),
    );

    if (selectedTime == null || !mounted) return;

    final updatedPreferences = isStart
        ? preferences.copyWith(
            quietStartHour: selectedTime.hour,
            quietStartMinute: selectedTime.minute,
          )
        : preferences.copyWith(
            quietEndHour: selectedTime.hour,
            quietEndMinute: selectedTime.minute,
          );

    await _savePreferences(updatedPreferences);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<NotificationPreferences>(
      stream: _preferencesStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Card(
            child: ListTile(
              title: const Text('Could not load notification preferences.'),
              trailing: IconButton(
                onPressed: _refresh,
                icon: const Icon(Icons.refresh),
                tooltip: 'Try again',
              ),
            ),
          );
        }

        if (!snapshot.hasData ||
            snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final preferences = snapshot.data!;

        final startTime = TimeOfDay(
          hour: preferences.quietStartHour,
          minute: preferences.quietStartMinute,
        );

        final endTime = TimeOfDay(
          hour: preferences.quietEndHour,
          minute: preferences.quietEndMinute,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notification Preferences',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.notifications_outlined),
                    title: const Text('Allow notifications'),
                    subtitle: const Text(
                      'Receive personal reminders and general wellness updates.',
                    ),
                    value: preferences.enabled,
                    onChanged: _isSaving
                        ? null
                        : (value) {
                            _toggleNotifications(preferences, value);
                          },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.bedtime_outlined),
                    title: const Text('Quiet hours'),
                    subtitle: const Text(
                      'Pause reminders during selected hours.',
                    ),
                    value: preferences.quietHoursEnabled,
                    onChanged: _isSaving
                        ? null
                        : (value) {
                            _savePreferences(
                              preferences.copyWith(quietHoursEnabled: value),
                            );
                          },
                  ),
                  if (preferences.quietHoursEnabled) ...[
                    ListTile(
                      leading: const Icon(Icons.access_time),
                      title: const Text('Start time'),
                      trailing: Text(startTime.format(context)),
                      enabled: !_isSaving,
                      onTap: _isSaving
                          ? null
                          : () => _pickQuietTime(preferences, isStart: true),
                    ),
                    ListTile(
                      leading: const Icon(Icons.access_time),
                      title: const Text('End time'),
                      trailing: Text(endTime.format(context)),
                      enabled: !_isSaving,
                      onTap: _isSaving
                          ? null
                          : () => _pickQuietTime(preferences, isStart: false),
                    ),
                  ],
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daily reminder limit',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<int>(
                          segments: const [
                            ButtonSegment<int>(
                              value: 1,
                              label: Text('1 reminder'),
                            ),
                            ButtonSegment<int>(
                              value: 2,
                              label: Text('2 reminders'),
                            ),
                          ],
                          selected: {preferences.dailyLimit},
                          onSelectionChanged: _isSaving
                              ? null
                              : (selection) {
                                  _savePreferences(
                                    preferences.copyWith(
                                      dailyLimit: selection.first,
                                    ),
                                  );
                                },
                        ),
                      ],
                    ),
                  ),
                  if (_isSaving) const LinearProgressIndicator(),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Quiet hours and daily limits help reduce '
                    'unwanted reminders. These preferences '
                    'control when personal reminders should '
                    'be delivered or skipped.',
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
