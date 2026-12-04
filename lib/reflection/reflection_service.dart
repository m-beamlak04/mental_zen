import '../models/mood.dart';
import '../models/mood_summary.dart';
import '../models/reflection_prompt.dart';

class ReflectionService {
  static const String baselinePrompt = 'How was your day?';

  ReflectionPrompt generalPrompt(String explanation) {
    return ReflectionPrompt(
      prompt: baselinePrompt,
      explanation: explanation,
      category: ReflectionCategory.general,
    );
  }

  ReflectionPrompt generatePrompt(List<Mood> moods) {
    final dates = <String>{};

    for (final mood in moods) {
      final parsedDate = DateTime.tryParse(mood.date);

      if (mood.rating < 1 ||
          mood.rating > 5 ||
          parsedDate == null ||
          parsedDate.toIso8601String().split('T').first != mood.date ||
          !dates.add(mood.date)) {
        return generalPrompt(
          'We couldn\'t reliably identify a mood pattern, so here\'s a general '
          'reflection prompt instead',
        );
      }
    }

    if (moods.length > 7) {
      return generalPrompt(
        'We couldn\'t load your recent mood entries, so here\'s a general '
        'reflection prompt instead',
      );
    }

    final summary = MoodSummary.fromMoods(moods);

    switch (summary.trend) {
      case MoodTrend.improving:
        return const ReflectionPrompt(
          prompt: 'What is something that helped you feel better this week?',
          explanation: 'Your mood ratings have generally increased over the past seven days.',
          category: ReflectionCategory.improving,
        );

      case MoodTrend.declining:
        return const ReflectionPrompt(
          prompt:
              'What has been challenging lately, and what might '
              'help you feel supported?',
          explanation: 'Your mood ratings have generally decreased over the past seven days.',
          category: ReflectionCategory.declining,
        );

      case MoodTrend.stable:
        return const ReflectionPrompt(
          prompt:
              'What daily habits or experiences have influenced '
              'how you feel lately?',
          explanation:
              'Your mood ratings have remained relatively consistent over the past '
              'seven days',
          category: ReflectionCategory.stable,
        );

      case MoodTrend.insufficientData:
        return generalPrompt(
          'There aren\'t enough mood entries to identify a pattern yet. Record '
          'your mood on at least three days to receive a personalized prompt.',
        );
    }
  }
}
