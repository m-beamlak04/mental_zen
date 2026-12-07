import 'mood.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

enum MoodTrend { insufficientData, improving, declining, stable }

class MoodSummary {
  final String period;
  final double? averageRating;
  final int entryCount;
  final DateTime updatedAt;
  final MoodTrend trend;

  const MoodSummary({
    required this.period,
    required this.averageRating,
    required this.entryCount,
    required this.updatedAt,
    required this.trend,
  });

  int get missingDays => 7 - entryCount;

  bool get hasSufficientData => entryCount >= 3;

  factory MoodSummary.fromFirestore(Map<String, dynamic> data) {
    return MoodSummary(
      period: data['period'] as String,
      averageRating: (data['averageRating'] as num?)?.toDouble(),
      entryCount: data['entryCount'] as int,
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      trend: MoodTrend.values.byName(data['trend'] as String),
    );
  }

  factory MoodSummary.fromMoods(List<Mood> moods) {
    final validMoods = moods
        .where((mood) => mood.rating >= 1 && mood.rating <= 5)
        .toList();

    validMoods.sort((a, b) => a.date.compareTo(b.date));

    final entryCount = validMoods.length;

    double? averageRating;
    MoodTrend trend = MoodTrend.insufficientData;

    if (entryCount > 0) {
      final total = validMoods.fold<int>(
        0,
        (total, mood) => total + mood.rating,
      );

      averageRating = total / entryCount;
    }

    if (entryCount >= 3) {
      final midpoint = entryCount ~/ 2;

      final earlierMoods = validMoods.take(midpoint).toList();
      final laterMoods = validMoods.skip(midpoint).toList();

      final earlierAverage =
          earlierMoods.fold<int>(0, (total, mood) => total + mood.rating) /
          earlierMoods.length;

      final laterAverage =
          laterMoods.fold<int>(0, (total, mood) => total + mood.rating) /
          laterMoods.length;

      final difference = laterAverage - earlierAverage;

      if (difference >= 0.5) {
        trend = MoodTrend.improving;
      } else if (difference <= -0.5) {
        trend = MoodTrend.declining;
      } else {
        trend = MoodTrend.stable;
      }
    }

    return MoodSummary(
      period: 'Last 7 days',
      averageRating: averageRating,
      entryCount: entryCount,
      updatedAt: DateTime.now(),
      trend: trend,
    );
  }
}
