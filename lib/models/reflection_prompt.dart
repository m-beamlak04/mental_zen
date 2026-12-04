enum ReflectionCategory { improving, declining, stable, general }

class ReflectionPrompt {
  final String prompt;
  final String explanation;
  final ReflectionCategory category;

  const ReflectionPrompt({
    required this.prompt,
    required this.explanation,
    required this.category,
  });

  bool get isPersonalized => category != ReflectionCategory.general;
}
