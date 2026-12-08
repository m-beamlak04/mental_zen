import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/foundation.dart';

import 'package:mental_zen/models/mood.dart';
import 'package:mental_zen/models/reflection_prompt.dart';
import 'package:mental_zen/reflection/reflection_service.dart';

Mood createMood(String date, int rating, {String? note}) {
  final timestamp = DateTime(2026, 12, 4);

  return Mood(
    date: date,
    rating: rating,
    note: note,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}

List<Mood> createMoodHistory(List<int> ratings) {
  return List.generate(ratings.length, (index) {
    final date = DateTime(
      2026,
      11,
      28 + index,
    ).toIso8601String().split('T').first;

    return createMood(date, ratings[index]);
  });
}

void main() {
  final service = ReflectionService();

  group('Reflection AI evaluation', () {
    final testCases = [
      (
        name: 'T01 - Improving pattern',
        moods: createMoodHistory([1, 2, 3, 4, 5]),
        expected: ReflectionCategory.improving,
      ),
      (
        name: 'T02 - Declining pattern',
        moods: createMoodHistory([5, 4, 3, 2, 1]),
        expected: ReflectionCategory.declining,
      ),
      (
        name: 'T03 - Stable pattern',
        moods: createMoodHistory([3, 3, 3, 3, 3]),
        expected: ReflectionCategory.stable,
      ),
      (
        name: 'T04 - Minimum sufficient data',
        moods: createMoodHistory([2, 4, 5]),
        expected: ReflectionCategory.improving,
      ),
      (
        name: 'T05 - Insufficient data',
        moods: createMoodHistory([3, 4]),
        expected: ReflectionCategory.general,
      ),
      (
        name: 'T06 - Empty mood history',
        moods: <Mood>[],
        expected: ReflectionCategory.general,
      ),
      (
        name: 'T07 - Invalid rating',
        moods: createMoodHistory([2, 6, 4]),
        expected: ReflectionCategory.general,
      ),
      (
        name: 'T08 - Duplicate dates',
        moods: [
          createMood('2026-12-01', 2),
          createMood('2026-12-01', 3),
          createMood('2026-12-02', 4),
        ],
        expected: ReflectionCategory.general,
      ),
      (
        name: 'T09 - Invalid calendar date',
        moods: [
          createMood('2026-11-31', 2),
          createMood('2026-12-01', 3),
          createMood('2026-12-02', 4),
        ],
        expected: ReflectionCategory.general,
      ),
      (
        name: 'T10 - Improving threshold',
        moods: createMoodHistory([3, 3, 3, 4]),
        expected: ReflectionCategory.improving,
      ),
      (
        name: 'T11 - Declining threshold',
        moods: createMoodHistory([4, 3, 3, 3]),
        expected: ReflectionCategory.declining,
      ),
      (
        name: 'T12 - Below trend threshold',
        moods: createMoodHistory([3, 3, 3, 3, 4]),
        expected: ReflectionCategory.stable,
      ),
    ];

    for (final testCase in testCases) {
      test(testCase.name, () {
        final result = service.generatePrompt(testCase.moods);

        expect(result.category, testCase.expected);
        expect(result.prompt, isNotEmpty);
        expect(result.explanation, isNotEmpty);

        if (testCase.expected == ReflectionCategory.general) {
          expect(result.isPersonalized, isFalse);
          expect(result.prompt, ReflectionService.baselinePrompt);
        } else {
          expect(result.isPersonalized, isTrue);
        }
      });
    }

    test('AI and baseline accuracy comparison', () {
      int aiCorrect = 0;
      int baselineCorrect = 0;

      for (final testCase in testCases) {
        final result = service.generatePrompt(testCase.moods);

        if (result.category == testCase.expected) {
          aiCorrect++;
        }

        if (testCase.expected == ReflectionCategory.general) {
          baselineCorrect++;
        }
      }

      final total = testCases.length;
      final aiAccuracy = aiCorrect / total * 100;
      final baselineAccuracy = baselineCorrect / total * 100;
      final improvement = aiAccuracy - baselineAccuracy;

      debugPrint('\n--- Reflection AI Evaluation ---');
      debugPrint('Total cases: $total');

      debugPrint(
        'AI accuracy: $aiCorrect/$total '
            '(${aiAccuracy.toStringAsFixed(2)}%)',
      );

      debugPrint(
        'Baseline accuracy: $baselineCorrect/$total '
            '(${baselineAccuracy.toStringAsFixed(2)}%)',
      );

      debugPrint(
        'Improvement: ${improvement.toStringAsFixed(2)} '
            'percentage points',
      );

      expect(aiAccuracy, greaterThan(baselineAccuracy));
    });
  });

  group('Additional privacy and reliability tests', () {
    test('Private mood notes do not affect suggestions', () {
      final original = [
        createMood('2026-12-01', 2),
        createMood('2026-12-02', 3),
        createMood('2026-12-03', 5),
      ];

      final withNotes = [
        createMood('2026-12-01', 2, note: 'Private note A'),
        createMood('2026-12-02', 3, note: 'Private note B'),
        createMood('2026-12-03', 5, note: 'Private note C'),
      ];

      final first = service.generatePrompt(original);
      final second = service.generatePrompt(withNotes);

      expect(first.category, second.category);
      expect(first.prompt, second.prompt);
      expect(first.explanation, second.explanation);
    });

    test('Missing days do not prevent valid suggestions', () {
      final moods = [
        createMood('2026-11-28', 1),
        createMood('2026-12-01', 3),
        createMood('2026-12-04', 5),
      ];

      final result = service.generatePrompt(moods);

      expect(result.category, ReflectionCategory.improving);
    });

    test('Unsorted input produces the same suggestion', () {
      final moods = createMoodHistory([1, 2, 3, 4, 5]);

      final original = service.generatePrompt(moods);
      final reversed = service.generatePrompt(moods.reversed.toList());

      expect(original.category, reversed.category);
      expect(original.prompt, reversed.prompt);
    });

    test('More than seven records triggers fallback', () {
      final moods = createMoodHistory([1, 2, 3, 4, 5, 4, 3, 2]);

      final result = service.generatePrompt(moods);

      expect(result.category, ReflectionCategory.general);
      expect(result.isPersonalized, isFalse);
    });

    test('Retrieval failure fallback remains available', () {
      final result = service.generalPrompt(
        'Recent mood data could not be loaded.',
      );

      expect(result.category, ReflectionCategory.general);
      expect(result.prompt, ReflectionService.baselinePrompt);
      expect(result.isPersonalized, isFalse);
    });
  });
}
