import 'package:flutter/material.dart';

import '../models/reminder_delivery.dart';

class ReminderDeliveryCard extends StatelessWidget {
  final Stream<Map<String, ReminderDelivery>> deliveryStream;

  const ReminderDeliveryCard({super.key, required this.deliveryStream});

  Widget _buildStatus(String title, ReminderDelivery? delivery) {
    String status;
    String reason;
    IconData icon;
    Color color;

    switch (delivery?.status) {
      case 'sent':
        status = 'Sent';
        reason = delivery!.reason;
        icon = Icons.check_circle_outline;
        color = Colors.green;
        break;

      case 'suppressed':
        status = 'Skipped';
        reason = delivery!.reason;
        icon = Icons.notifications_off_outlined;
        color = Colors.orange;
        break;

      case 'failed':
        status = 'Failed';
        reason = delivery!.reason;
        icon = Icons.error_outline;
        color = Colors.red;
        break;

      case 'pending':
        status = 'Processing';
        reason = 'The notification attempt is in progress.';
        icon = Icons.hourglass_empty;
        color = Colors.blue;
        break;

      default:
        status = 'Not sent';
        reason = 'This reminder has not been sent today.';
        icon = Icons.schedule;
        color = Colors.grey;
    }

    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            status,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(reason),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Today's Reminder Activity",
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            StreamBuilder<Map<String, ReminderDelivery>>(
              stream: deliveryStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text('Unable to load reminder activity.');
                }

                if (!snapshot.hasData ||
                    snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final deliveries = snapshot.data!;

                return Column(
                  children: [
                    _buildStatus('Mood Reminder', deliveries['mood']),
                    const Divider(),
                    _buildStatus('Journal Reminder', deliveries['journal']),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            const Text(
              'Each reminder is processed at most once per day. '
              'Sent means the notification was accepted by '
              'the notification service.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
