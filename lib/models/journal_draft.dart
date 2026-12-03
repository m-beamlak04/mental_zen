class JournalDraft {
  final String title;
  final String body;
  final DateTime? originalUpdatedAt;

  const JournalDraft({
    required this.title,
    required this.body,
    this.originalUpdatedAt,
  });

  factory JournalDraft.fromJson(Map<String, dynamic> data) {
    return JournalDraft(
      title: data['title'] as String,
      body: data['body'] as String,
      originalUpdatedAt: data['originalUpdatedAt'] == null
          ? null
          : DateTime.parse(data['originalUpdatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'body': body,
      'originalUpdatedAt': originalUpdatedAt?.toIso8601String(),
    };
  }
}
