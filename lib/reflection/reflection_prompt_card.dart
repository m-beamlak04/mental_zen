import 'package:flutter/material.dart';

import '../models/mood.dart';
import '../models/reflection_prompt.dart';
import '../mood/mood_service.dart';
import 'reflection_service.dart';

class ReflectionPromptCard extends StatefulWidget {
  const ReflectionPromptCard({super.key});

  @override
  State<ReflectionPromptCard> createState() => _ReflectionPromptCardState();
}

class _ReflectionPromptCardState extends State<ReflectionPromptCard> {
  final MoodService _moodService = MoodService();
  final ReflectionService _reflectionService = ReflectionService();

  late Stream<List<Mood>> _moodStream;

  @override
  void initState() {
    super.initState();
    _moodStream = _moodService.watchRecentMoods();
  }

  Widget _buildPrompt(ReflectionPrompt reflection) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          reflection.isPersonalized
              ? 'Mood-based suggestion'
              : 'General reflection',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),

        Text(reflection.prompt, style: theme.textTheme.titleMedium),

        const Divider(height: 24),

        Row(
          children: [
            Icon(
              Icons.info_outline,
              size: 18,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Text('Why this prompt?', style: theme.textTheme.titleSmall),
          ],
        ),

        const SizedBox(height: 8),
        Text(reflection.explanation, style: theme.textTheme.bodySmall),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text('Reflection AI', style: theme.textTheme.titleMedium),
              ],
            ),

            const SizedBox(height: 12),

            StreamBuilder<List<Mood>>(
              stream: _moodStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _buildPrompt(
                    _reflectionService.generalPrompt(
                      'Recent mood data could not be loaded. '
                      'A general reflection prompt is provided instead.',
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                final reflection = _reflectionService.generatePrompt(
                  snapshot.data ?? [],
                );

                return _buildPrompt(reflection);
              },
            ),

            const SizedBox(height: 16),

            Text(
              'How it works: Reflection AI uses your mood ratings '
              'and dates from the past seven days to suggest a prompt. '
              'Your private notes, journal entries and images are not analyzed.',
              style: theme.textTheme.bodySmall,
            ),

            const SizedBox(height: 8),

            Text(
              'This suggestion is optional and intended for personal '
              'reflection, not medical advice or diagnosis.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
