class JournalDraft {
  final String title;
  final String body;

  const JournalDraft({required this.title, required this.body});

  factory JournalDraft.fromJson(Map<String, dynamic> data) {
    return JournalDraft(
      title: data['title'] as String,
      body: data['body'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {'title': title, 'body': body};
  }
}
