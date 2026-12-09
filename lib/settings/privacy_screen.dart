import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../journal/journal_service.dart';
import '../journal/journal_draft_service.dart';
import '../mood/mood_service.dart';

class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  final JournalService _journalService = JournalService();
  final JournalDraftService _draftService = JournalDraftService();
  final MoodService _moodService = MoodService();

  bool _isDeleting = false;

  Future<void> _deleteData({required bool isJournal}) async {
    if (_isDeleting) return;

    final dataType = isJournal ? 'journal' : 'mood';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete All $dataType Data?'),
        content: Text(
          isJournal
              ? 'This will delete all your journal entries, '
                    'associated images, and drafts on this device. '
                    'This action cannot be undone.'
              : 'This will delete all your mood records. '
                    'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true || _isDeleting) return;

    setState(() {
      _isDeleting = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw StateError('User is not authenticated.');
      }

      if (isJournal) {
        await _journalService.deleteAllEntries();
        await _draftService.clearAllDrafts(uid: user.uid);
      } else {
        await _moodService.deleteAllMoods();
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('All $dataType data deleted successfully.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to complete $dataType data deletion. '
            'Some data may already have been deleted. Please retry.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final errorColor = colors.error;
    return PopScope(
      canPop: !_isDeleting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Privacy')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              color: colors.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: colors.primary,
                      child: Icon(
                        Icons.verified_user_outlined,
                        size: 32,
                        color: colors.onPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Your data is private',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Your journal entries and mood records '
                      'are protected by account-based access controls.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('Manage Your Data', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.menu_book_outlined, color: errorColor),
                    title: Text(
                      'Delete All Journal Data',
                      style: TextStyle(color: errorColor),
                    ),
                    subtitle: const Text(
                      'Delete journal entries, associated images, '
                      'and local drafts.',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    enabled: !_isDeleting,
                    onTap: () => _deleteData(isJournal: true),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  ListTile(
                    leading: Icon(Icons.mood_outlined, color: errorColor),
                    title: Text(
                      'Delete All Mood Data',
                      style: TextStyle(color: errorColor),
                    ),
                    subtitle: const Text('Delete your recorded mood history.'),
                    trailing: const Icon(Icons.chevron_right),
                    enabled: !_isDeleting,
                    onTap: () => _deleteData(isJournal: false),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Card(
              color: colors.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: colors.onErrorContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Important',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colors.onErrorContainer,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Deleting your data does not delete '
                            'your account. These actions cannot be undone.',
                            style: TextStyle(color: colors.onErrorContainer),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_isDeleting) ...[
              const SizedBox(height: 24),
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 12),
              const Center(child: Text('Deleting your data...')),
            ],
          ],
        ),
      ),
    );
  }
}
