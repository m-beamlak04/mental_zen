import 'package:flutter/material.dart';

import '../models/mood.dart';
import '../models/mood_summary.dart';
import 'mood_service.dart';

class MoodTrendsScreen extends StatefulWidget {
  const MoodTrendsScreen({super.key});

  @override
  State<MoodTrendsScreen> createState() => _MoodTrendsScreenState();
}

class _MoodTrendsScreenState extends State<MoodTrendsScreen> {
  final MoodService _moodService = MoodService();

  late Stream<List<Mood>> _moodStream;
  late Stream<MoodSummary?> _backendSummaryStream;
  late DateTime _today;

  @override
  void initState() {
    super.initState();

    _today = DateTime.now();
    _moodStream = _moodService.watchRecentMoods();
    _backendSummaryStream = _moodService.watchBackendMoodSummary();
  }

  void _refresh() {
    setState(() {
      _today = DateTime.now();
      _moodStream = _moodService.watchRecentMoods();
      _backendSummaryStream = _moodService.watchBackendMoodSummary();
    });
  }

  String _formatDate(DateTime date) {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  bool _isMatchingSummary(MoodSummary backend, MoodSummary local) {
    final backendAverage = backend.averageRating;
    final localAverage = local.averageRating;

    final averagesMatch =
        backendAverage == localAverage ||
        (backendAverage != null &&
            localAverage != null &&
            (backendAverage - localAverage).abs() < 0.0001);

    return backend.entryCount == local.entryCount &&
        backend.trend == local.trend &&
        averagesMatch;
  }

  String _trendLabel(MoodTrend trend) {
    switch (trend) {
      case MoodTrend.improving:
        return 'Improving';
      case MoodTrend.declining:
        return 'Declining';
      case MoodTrend.stable:
        return 'Stable';
      case MoodTrend.insufficientData:
        return 'Insufficient data';
    }
  }

  String _trendDescription(MoodTrend trend) {
    switch (trend) {
      case MoodTrend.improving:
        return 'Your later recorded ratings are generally '
            'higher than your earlier ratings.';
      case MoodTrend.declining:
        return 'Your later recorded ratings are generally '
            'lower than your earlier ratings.';
      case MoodTrend.stable:
        return 'Your earlier and later recorded ratings '
            'have similar averages.';
      case MoodTrend.insufficientData:
        return 'Record at least three daily moods to '
            'view a mood trend.';
    }
  }

  IconData _trendIcon(MoodTrend trend) {
    switch (trend) {
      case MoodTrend.improving:
        return Icons.trending_up;
      case MoodTrend.declining:
        return Icons.trending_down;
      case MoodTrend.stable:
        return Icons.trending_flat;
      case MoodTrend.insufficientData:
        return Icons.info_outline;
    }
  }

  Widget _buildSummaryCard(String label, String value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 8),
            Text(label, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }

  Widget _buildMoodChart(List<Mood> moods) {
    final ratings = {
      for (final mood in moods)
        if (mood.rating >= 1 && mood.rating <= 5) mood.date: mood.rating,
    };

    final days = List.generate(
      7,
      (index) => DateTime(_today.year, _today.month, _today.day - 6 + index),
    );

    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Daily Mood Ratings',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: days.map((date) {
                final rating = ratings[_formatDate(date)];

                return Expanded(
                  child: Semantics(
                    label:
                        '${_formatDate(date)}: '
                        '${rating == null ? "Not recorded" : "$rating out of 5"}',
                    excludeSemantics: true,
                    child: Column(
                      children: [
                        Text(rating?.toString() ?? '—'),
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 110,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: TweenAnimationBuilder<double>(
                              tween: Tween<double>(
                                begin: rating == null ? 4.0 : 0.0,
                                end: rating == null ? 4.0 : rating * 22.0,
                              ),
                              duration: const Duration(milliseconds: 600),
                              curve: Curves.easeOutCubic,
                              builder: (context, height, child) {
                                return Container(
                                  width: 24,
                                  height: height,
                                  decoration: BoxDecoration(
                                    color: rating == null
                                        ? Colors.grey.shade300
                                        : Theme.of(context).colorScheme.primary,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          weekdays[date.weekday - 1],
                          style: const TextStyle(fontSize: 11),
                        ),
                        Text(
                          '${date.month}/${date.day}',
                          style: const TextStyle(fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            const Text(
              'Scale: 1 (Awful) to 5 (Great). '
              'A dash means no valid rating was recorded.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendCard(MoodSummary summary) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _trendIcon(summary.trend),
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _trendLabel(summary.trend),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(_trendDescription(summary.trend)),
            const SizedBox(height: 12),
            Text(
              '${summary.missingDays} of 7 days '
              'have no valid recorded rating.',
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'How It\'s Calculated',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Mood trends compare the average of your earlier '
              'and later recorded ratings within the last 7 days. '
              'A difference of 0.5 or more indicates an improving '
              'or declining pattern. Missing days are excluded, '
              'and at least 3 ratings are required.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 4),
            const Text(
              'Patterns are estimates based on available '
              'ratings and may not represent your overall mood.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mood Trends'),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh mood trends',
          ),
        ],
      ),
      body: StreamBuilder<List<Mood>>(
        stream: _moodStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unable to load mood trends.'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _refresh,
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            );
          }

          if (!snapshot.hasData ||
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final moods = snapshot.data!;
          final localSummary = MoodSummary.fromMoods(moods);

          return StreamBuilder<MoodSummary?>(
            stream: _backendSummaryStream,
            builder: (context, backendSnapshot) {
              final backendSummary = backendSnapshot.data;

              final useBackend =
                  !backendSnapshot.hasError &&
                  backendSummary != null &&
                  _isMatchingSummary(backendSummary, localSummary);

              final summary = useBackend ? backendSummary : localSummary;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Your Mood Overview',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(summary.period),
                  const SizedBox(height: 4),
                  Text(
                    useBackend ? 'Cloud summary' : 'Locally calculated summary',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryCard(
                          'Average Mood',
                          summary.averageRating == null
                              ? '—'
                              : '${summary.averageRating!.toStringAsFixed(1)}/5',
                          Icons.mood,
                        ),
                      ),
                      Expanded(
                        child: _buildSummaryCard(
                          'Days Recorded',
                          '${summary.entryCount}/7',
                          Icons.calendar_today,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildMoodChart(moods),
                  const SizedBox(height: 12),
                  _buildTrendCard(summary),
                  const SizedBox(height: 16),
                  const Text(
                    'Mood trends are provided for personal '
                    'reflection only. They are not a medical '
                    'or mental health diagnosis.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
