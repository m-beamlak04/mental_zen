import 'package:flutter/material.dart';

import '../models/reminder.dart';
import 'reminder_service.dart';
import 'notification_preferences_card.dart';
import '../models/reminder_delivery.dart';
import 'reminder_delivery_card.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  final ReminderService _reminderService = ReminderService();

  late Stream<List<Reminder>> _remindersStream;
  late Stream<Map<String, ReminderDelivery>> _deliveryStream;

  final Set<String> _savingReminders = {};

  @override
  void initState() {
    super.initState();

    _remindersStream = _reminderService.watchReminders();
    _deliveryStream = _reminderService.watchTodayDeliveries();
  }

  void _refresh() {
    setState(() {
      _remindersStream = _reminderService.watchReminders();
      _deliveryStream = _reminderService.watchTodayDeliveries();
    });
  }

  Reminder _getReminder(
    List<Reminder> reminders,
    String type,
    int defaultHour,
  ) {
    for (final reminder in reminders) {
      if (reminder.type == type) {
        return reminder;
      }
    }

    return Reminder(
      id: type,
      type: type,
      hour: defaultHour,
      minute: 0,
      enabled: false,
      updatedAt: DateTime.now(),
    );
  }

  Future<void> _saveReminder({
    required String type,
    required int hour,
    required int minute,
    required bool enabled,
  }) async {
    if (_savingReminders.contains(type)) return;

    setState(() {
      _savingReminders.add(type);
    });

    try {
      await _reminderService.saveReminder(
        type: type,
        hour: hour,
        minute: minute,
        enabled: enabled,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reminder preferences saved.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not save reminder preferences. '
            'Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _savingReminders.remove(type);
        });
      }
    }
  }

  Future<void> _pickTime(Reminder reminder) async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: reminder.hour, minute: reminder.minute),
    );

    if (selectedTime == null || !mounted) return;

    await _saveReminder(
      type: reminder.type,
      hour: selectedTime.hour,
      minute: selectedTime.minute,
      enabled: reminder.enabled,
    );
  }

  Widget _buildReminderCard({
    required Reminder reminder,
    required String title,
    required String description,
    required IconData icon,
  }) {
    final isSaving = _savingReminders.contains(reminder.type);

    final time = TimeOfDay(hour: reminder.hour, minute: reminder.minute);

    return Card(
      child: Column(
        children: [
          SwitchListTile(
            secondary: Icon(icon, color: Theme.of(context).colorScheme.primary),
            title: Text(title),
            subtitle: Text(description),
            value: reminder.enabled,
            onChanged: isSaving
                ? null
                : (enabled) {
                    _saveReminder(
                      type: reminder.type,
                      hour: reminder.hour,
                      minute: reminder.minute,
                      enabled: enabled,
                    );
                  },
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.access_time),
            title: const Text('Reminder time'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(time.format(context)),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right),
              ],
            ),
            enabled: !isSaving,
            onTap: isSaving ? null : () => _pickTime(reminder),
          ),
          if (isSaving) const LinearProgressIndicator(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders'),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh reminders',
          ),
        ],
      ),
      body: StreamBuilder<List<Reminder>>(
        stream: _remindersStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load reminders.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _refresh,
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            );
          }

          if (!snapshot.hasData ||
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final reminders = snapshot.data!;

          final moodReminder = _getReminder(reminders, 'mood', 20);

          final journalReminder = _getReminder(reminders, 'journal', 21);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Personal Reminders',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text(
                'Set reminders to help you build healthy '
                'daily habits at your own pace.',
              ),
              const SizedBox(height: 24),
              _buildReminderCard(
                reminder: moodReminder,
                title: 'Mood Reminder',
                description: 'Record your daily mood.',
                icon: Icons.mood,
              ),
              const SizedBox(height: 12),
              _buildReminderCard(
                reminder: journalReminder,
                title: 'Journal Reminder',
                description: 'Take time to reflect on your day.',
                icon: Icons.menu_book_outlined,
              ),
              const SizedBox(height: 24),
              const NotificationPreferencesCard(),
              const SizedBox(height: 24),

              ReminderDeliveryCard(deliveryStream: _deliveryStream),

              const SizedBox(height: 24),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Each reminder can be enabled or disabled '
                      'independently. Your preferences are '
                      'saved to your account.',
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
