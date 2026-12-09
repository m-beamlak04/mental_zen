import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/wellness_resource.dart';
import 'wellness_service.dart';

import 'dart:async';

import '../analytics/analytics_service.dart';

class WellnessScreen extends StatefulWidget {
  const WellnessScreen({super.key});

  @override
  State<WellnessScreen> createState() => _WellnessScreenState();
}

class _WellnessScreenState extends State<WellnessScreen> {
  final WellnessService _wellnessService = WellnessService();

  late Stream<List<WellnessResource>> _resourceStream;
  late Stream<Set<String>> _savedResourceStream;
  Stream<List<WellnessResource>>? _filteredResourceStream;

  String _selectedCategory = 'All';

  final Set<String> _updatingResources = {};

  @override
  void initState() {
    super.initState();
    _resourceStream = _wellnessService.watchResources();
    _savedResourceStream = _wellnessService.watchSavedResources();
  }

  void _refresh() {
    setState(() {
      _resourceStream = _wellnessService.watchResources();
      _savedResourceStream = _wellnessService.watchSavedResources();

      _filteredResourceStream =
          _selectedCategory == 'All' || _selectedCategory == 'Saved'
          ? null
          : _wellnessService.watchResources(category: _selectedCategory);
    });
  }

  Future<void> _toggleSaved(WellnessResource resource, bool isSaved) async {
    if (_updatingResources.contains(resource.id)) return;

    setState(() {
      _updatingResources.add(resource.id);
    });

    try {
      if (isSaved) {
        await _wellnessService.removeSavedResource(resource.id);
      } else {
        await _wellnessService.saveResource(resource.id);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isSaved ? 'Resource removed from saved.' : 'Resource saved.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to update saved resource.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _updatingResources.remove(resource.id);
        });
      }
    }
  }

  Future<void> _openResource(String url, {bool trackAnalytics = true}) async {
    try {
      final uri = Uri.parse(url);

      if (uri.scheme != 'https' || uri.host.isEmpty) {
        throw ArgumentError('Invalid resource URL.');
      }

      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!opened) {
        throw StateError('Unable to open resource.');
      }

      if (trackAnalytics) {
        unawaited(AnalyticsService.wellnessResourceOpened());
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open this resource.')),
      );
    }
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Mindfulness':
        return Icons.air;
      case 'Stress':
        return Icons.favorite_outline;
      case 'Sleep':
        return Icons.bedtime_outlined;
      case 'Self-Care':
        return Icons.spa_outlined;
      default:
        return Icons.menu_book_outlined;
    }
  }

  Widget _buildFilters(List<WellnessResource> resources) {
    final resourceCategories =
        resources.map((resource) => resource.category).toSet().toList()..sort();

    final categories = ['All', ...resourceCategories, 'Saved'];

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: categories.map((category) {
        return ChoiceChip(
          label: Text(category),
          selected: _selectedCategory == category,
          onSelected: (_) {
            if (_selectedCategory == category) return;

            setState(() {
              _selectedCategory = category;

              _filteredResourceStream = category == 'All' || category == 'Saved'
                  ? null
                  : _wellnessService.watchResources(category: category);
            });
          },
        );
      }).toList(),
    );
  }

  Widget _buildResourceCard(WellnessResource resource, bool isSaved) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _categoryIcon(resource.category),
                  size: 30,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        resource.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        resource.category,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: isSaved ? 'Remove bookmark' : 'Save resource',
                  onPressed: _updatingResources.contains(resource.id)
                      ? null
                      : () => _toggleSaved(resource, isSaved),
                  icon: Icon(
                    isSaved ? Icons.bookmark : Icons.bookmark_border,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(resource.description),
            const SizedBox(height: 12),
            Text(
              'Source: ${resource.source}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: () => _openResource(resource.url),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('View Resource'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDisclosures() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Important Information',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'These resources are provided for educational purposes '
              'and are not a substitute for professional mental '
              'health care.',
              style: TextStyle(fontSize: 12),
            ),
            const Divider(height: 24),
            Text(
              'Need Immediate Support?',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Mental Zen is not a crisis response service. '
              'In the United States, call or text 988 for crisis '
              'support. If you are in immediate danger, call 911. '
              'Outside the United States, contact your local '
              'emergency or crisis support service.',
              style: TextStyle(fontSize: 12),
            ),
            TextButton.icon(
              onPressed: () => _openResource(
                'https://988lifeline.org/',
                trackAnalytics: false,
              ),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('988 Suicide & Crisis Lifeline'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Column(
      children: [
        const Icon(Icons.error_outline, size: 40),
        const SizedBox(height: 12),
        const Text('Unable to load wellness resources.'),
        TextButton(onPressed: _refresh, child: const Text('Retry')),
      ],
    );
  }

  Widget _buildResourceList(
    List<WellnessResource> resources,
    Set<String> savedIds,
  ) {
    if (resources.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Text(
            _selectedCategory == 'Saved'
                ? 'No saved resources yet.'
                : 'No resources available.',
          ),
        ),
      );
    }

    return Column(
      children: resources.map((resource) {
        return _buildResourceCard(resource, savedIds.contains(resource.id));
      }).toList(),
    );
  }

  Widget _buildResources() {
    return StreamBuilder<List<WellnessResource>>(
      stream: _resourceStream,
      builder: (context, resourceSnapshot) {
        if (resourceSnapshot.hasError) {
          return _buildError();
        }

        if (!resourceSnapshot.hasData ||
            resourceSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final resources = resourceSnapshot.data!;

        return StreamBuilder<Set<String>>(
          stream: _savedResourceStream,
          builder: (context, savedSnapshot) {
            if (savedSnapshot.hasError) {
              return _buildError();
            }

            if (!savedSnapshot.hasData ||
                savedSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final savedIds = savedSnapshot.data!;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildFilters(resources),
                const SizedBox(height: 16),
                if (_filteredResourceStream != null)
                  StreamBuilder<List<WellnessResource>>(
                    stream: _filteredResourceStream,
                    builder: (context, filteredSnapshot) {
                      if (filteredSnapshot.hasError) {
                        return _buildError();
                      }

                      if (!filteredSnapshot.hasData ||
                          filteredSnapshot.connectionState ==
                              ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      return _buildResourceList(
                        filteredSnapshot.data!,
                        savedIds,
                      );
                    },
                  )
                else
                  _buildResourceList(
                    _selectedCategory == 'Saved'
                        ? resources.where((resource) {
                            return savedIds.contains(resource.id);
                          }).toList()
                        : resources,
                    savedIds,
                  ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wellness Resources'),
        actions: [
          IconButton(
            tooltip: 'Refresh resources',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Support Your Well-Being',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Explore educational resources from trusted organizations '
            'and save your favorites for later.',
          ),
          const SizedBox(height: 16),
          _buildResources(),
          const SizedBox(height: 16),
          _buildDisclosures(),
        ],
      ),
    );
  }
}
