class ReminderDelivery {
  final String status;
  final String reason;

  const ReminderDelivery({required this.status, required this.reason});

  factory ReminderDelivery.fromFirestore(Map<String, dynamic> data) {
    return ReminderDelivery(
      status: data['status'] as String,
      reason: data['reason'] as String,
    );
  }
}
