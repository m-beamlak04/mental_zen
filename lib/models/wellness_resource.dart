class WellnessResource {
  final String id;
  final String title;
  final String description;
  final String category;
  final String source;
  final String url;

  const WellnessResource({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.source,
    required this.url,
  });

  factory WellnessResource.fromFirestore(String id, Map<String, dynamic> data) {
    return WellnessResource(
      id: id,
      title: data['title'] as String,
      description: data['description'] as String,
      category: data['category'] as String,
      source: data['source'] as String,
      url: data['url'] as String,
    );
  }
}
