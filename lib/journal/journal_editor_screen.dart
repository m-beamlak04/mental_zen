import 'package:flutter/material.dart';

import '../models/journal_entry.dart';
import 'journal_service.dart';

import 'dart:io';

import 'package:image_picker/image_picker.dart';

import 'dart:typed_data';

import 'journal_storage_service.dart';

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../models/journal_draft.dart';
import 'journal_draft_service.dart';
import '../reflection/reflection_prompt_card.dart';
import '../config/remote_config_service.dart';
import '../analytics/analytics_service.dart';

class JournalEditorScreen extends StatefulWidget {
  final JournalEntry? entry;

  const JournalEditorScreen({super.key, this.entry});

  @override
  State<JournalEditorScreen> createState() => _JournalEditorScreenState();
}

class _JournalEditorScreenState extends State<JournalEditorScreen> {
  final JournalService _journalService = JournalService();
  final JournalStorageService _storageService = JournalStorageService();
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _imagePicker = ImagePicker();

  Future<Uint8List?>? _savedImageFuture;
  File? _selectedImage;
  double? _uploadProgress;
  bool _removeSavedImage = false;

  bool _isPickingImage = false;

  final TextEditingController _titleController = TextEditingController();

  final TextEditingController _bodyController = TextEditingController();
  final JournalDraftService _draftService = JournalDraftService();

  Timer? _autosaveTimer;

  late final String _uid;
  DateTime? _originalUpdatedAt;

  bool _isRestoringDraft = true;

  Future<void> _draftOperation = Future<void>.value();

  bool _isSaving = false;

  bool get _isEditing => widget.entry != null;

  @override
  void initState() {
    super.initState();
    if (!_isEditing) {
      unawaited(AnalyticsService.journalEditorOpened());
    }

    _uid = FirebaseAuth.instance.currentUser!.uid;
    _originalUpdatedAt = widget.entry?.updatedAt;

    if (_isEditing) {
      _titleController.text = widget.entry!.title;
      _bodyController.text = widget.entry!.body;

      final imagePath = widget.entry!.imagePath;

      if (imagePath != null) {
        _savedImageFuture = _storageService.downloadImage(imagePath);
      }
    }

    _titleController.addListener(_scheduleAutosave);
    _bodyController.addListener(_scheduleAutosave);

    _restoreDraft();
  }

  void _scheduleAutosave() {
    if (_isRestoringDraft || _isSaving) return;

    _autosaveTimer?.cancel();

    _autosaveTimer = Timer(const Duration(seconds: 1), () {
      _saveDraft();
    });
  }

  Future<void> _saveDraft() {
    final draft = JournalDraft(
      title: _titleController.text,
      body: _bodyController.text,
      originalUpdatedAt: _originalUpdatedAt,
    );

    final entryId = widget.entry?.id;

    _draftOperation = _draftOperation.then((_) async {
      try {
        await _draftService.saveDraft(
          uid: _uid,
          entryId: entryId,
          draft: draft,
        );
      } catch (_) {
        debugPrint('Unable to autosave journal draft.');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unable to autosave your journal text.'),
            ),
          );
        }
      }
    });

    return _draftOperation;
  }

  Future<void> _restoreDraft() async {
    try {
      final draft = await _draftService.loadDraft(
        uid: _uid,
        entryId: widget.entry?.id,
      );

      if (!mounted) return;

      if (draft != null &&
          (draft.title != _titleController.text ||
              draft.body != _bodyController.text)) {
        _originalUpdatedAt = draft.originalUpdatedAt;

        _titleController.text = draft.title;
        _bodyController.text = draft.body;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unsaved journal changes recovered.')),
        );
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to recover unfinished journal text.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isRestoringDraft = false;
        });
      }
    }
  }

  Future<void> _clearDraft() async {
    _autosaveTimer?.cancel();

    await _draftOperation;

    await _draftService.clearDraft(uid: _uid, entryId: widget.entry?.id);
  }

  @override
  void dispose() {
    final hasPendingAutosave = _autosaveTimer?.isActive ?? false;

    _autosaveTimer?.cancel();

    if (hasPendingAutosave && !_isSaving && !_isRestoringDraft) {
      _saveDraft();
    }

    _titleController.removeListener(_scheduleAutosave);
    _bodyController.removeListener(_scheduleAutosave);

    _titleController.dispose();
    _bodyController.dispose();

    super.dispose();
  }

  Future<void> _resolveConflict(JournalEntry latestEntry) async {
    final keepMyChanges = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Journal Conflict'),
        content: const Text(
          'This journal entry has changed since you started editing. '
          'Would you like to load the latest saved version '
          'or keep your unfinished text?\n\n'
          'Unsaved image changes will be discarded.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Load Latest'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Keep My Changes'),
          ),
        ],
      ),
    );

    if (!mounted || keepMyChanges == null) return;

    _originalUpdatedAt = latestEntry.updatedAt;

    setState(() {
      _selectedImage = null;
      _removeSavedImage = false;
      _savedImageFuture = latestEntry.imagePath == null
          ? null
          : _storageService.downloadImage(latestEntry.imagePath!);

      if (!keepMyChanges) {
        _titleController.text = latestEntry.title;
        _bodyController.text = latestEntry.body;
      }
    });

    if (keepMyChanges) {
      await _saveDraft();
    } else {
      await _clearDraft();
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          keepMyChanges
              ? 'Your text was kept. Review and update when ready.'
              : 'Latest journal version loaded.',
        ),
      ),
    );
  }

  Future<void> _saveEntry() async {
    if (_isSaving || _isPickingImage || _isRestoringDraft) return;

    if (!_formKey.currentState!.validate()) return;
    _autosaveTimer?.cancel();

    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();

    setState(() {
      _isSaving = true;
      _uploadProgress = null;
    });

    try {
      await _saveDraft();
      if (_isEditing) {
        await _journalService.updateEntry(
          id: widget.entry!.id,
          title: title,
          body: body,
          expectedUpdatedAt: _originalUpdatedAt,
          image: _selectedImage,
          removeImage: _removeSavedImage,
          onProgress: (progress) {
            if (!mounted) return;

            setState(() {
              _uploadProgress = progress;
            });
          },
        );
      } else {
        await _journalService.createEntry(
          title: title,
          body: body,
          image: _selectedImage,
          onProgress: (progress) {
            if (!mounted) return;

            setState(() {
              _uploadProgress = progress;
            });
          },
        );

        unawaited(AnalyticsService.journalCreated());
      }

      try {
        await _clearDraft();
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Entry saved, but local draft cleanup failed.'),
            ),
          );
        }
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Journal entry updated successfully!'
                : 'Journal entry saved successfully!',
          ),
        ),
      );

      if (ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    } on JournalConflictException catch (conflict) {
      if (!mounted) return;

      try {
        await _resolveConflict(conflict.latestEntry);
      } catch (_) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to complete conflict recovery.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to save your entry. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _uploadProgress = null;
        });
      }
    }
  }

  Future<void> _deleteEntry() async {
    if (!_isEditing || _isSaving || _isPickingImage || _isRestoringDraft) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Journal Entry?'),
        content: const Text(
          'This entry will be permanently deleted. '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    setState(() => _isSaving = true);

    try {
      await _journalService.deleteEntry(widget.entry!.id);

      try {
        await _clearDraft();
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Entry deleted, but local draft cleanup failed.'),
            ),
          );
        }
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Journal entry deleted successfully!')),
      );

      if (ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to delete your entry.')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _pickImage() async {
    if (_isSaving || _isPickingImage) return;

    setState(() => _isPickingImage = true);

    try {
      final pickedImage = await _imagePicker.pickImage(
        source: ImageSource.gallery,
      );

      if (!mounted || pickedImage == null) return;

      final image = File(pickedImage.path);
      final imageSize = await image.length();

      if (!mounted) return;

      if (imageSize == 0) {
        throw ArgumentError('Image cannot be empty.');
      }

      if (imageSize > 5 * 1024 * 1024) {
        throw ArgumentError('Image must be 5 MB or smaller.');
      }

      _storageService.getImageContentType(image);

      setState(() {
        _selectedImage = image;
        _removeSavedImage = false;
      });
    } on ArgumentError catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message.toString())));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to select image. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isPickingImage = false);
      }
    }
  }

  void _removeSelectedImage() {
    if (_isSaving || _isPickingImage) return;

    setState(() {
      _selectedImage = null;
      _removeSavedImage = _savedImageFuture != null;
    });
  }

  Widget _buildImageAttachment() {
    final theme = Theme.of(context);

    final hasSavedImage = _savedImageFuture != null && !_removeSavedImage;

    final hasImage = _selectedImage != null || hasSavedImage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Image Attachment (Optional)', style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),

        if (_selectedImage != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              _selectedImage!,
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return const Text('Unable to display the selected image.');
              },
            ),
          )
        else if (hasSavedImage)
          FutureBuilder<Uint8List?>(
            future: _savedImageFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError || snapshot.data == null) {
                return const Text('Unable to load the saved image.');
              }

              return ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  snapshot.data!,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Text('Unable to display the saved image.');
                  },
                ),
              );
            },
          ),

        if (hasImage) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: _isSaving || _isPickingImage ? null : _pickImage,
                icon: const Icon(Icons.image_outlined),
                label: const Text('Replace'),
              ),
              TextButton.icon(
                onPressed: _isSaving || _isPickingImage
                    ? null
                    : _removeSelectedImage,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove'),
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                ),
              ),
            ],
          ),
        ] else
          OutlinedButton.icon(
            onPressed: _isSaving || _isPickingImage ? null : _pickImage,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: const Text('Attach Image'),
          ),

        const SizedBox(height: 8),
        Text(
          'JPEG, PNG or WebP. Maximum size: 5 MB.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Entry' : 'New Entry'),
        actions: [
          if (_isEditing)
            IconButton(
              onPressed: _isSaving || _isPickingImage || _isRestoringDraft
                  ? null
                  : _deleteEntry,
              icon: Icon(Icons.delete_outline, color: theme.colorScheme.error),
              tooltip: 'Delete Entry',
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isEditing ? 'Revisit your thoughts.' : "Let's reflect.",
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),

                Text(
                  'This is your private space to express yourself.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),

                if (!_isEditing)
                  ValueListenableBuilder<bool>(
                    valueListenable:
                        RemoteConfigService.reflectionAiEnabledNotifier,
                    builder: (context, enabled, child) {
                      if (!enabled) return const SizedBox.shrink();

                      return const Column(
                        children: [
                          ReflectionPromptCard(),
                          SizedBox(height: 24),
                        ],
                      );
                    },
                  ),

                Text('Title', style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _titleController,
                  enabled: !_isSaving && !_isRestoringDraft,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    hintText: 'Give your entry a title...',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a journal title.';
                    }

                    if (value.trim().length > 100) {
                      return 'Title cannot exceed 100 characters.';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 20),

                Text('Your thoughts', style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _bodyController,
                  enabled: !_isSaving && !_isRestoringDraft,
                  minLines: 8,
                  maxLines: 16,
                  maxLength: 10000,
                  keyboardType: TextInputType.multiline,
                  decoration: const InputDecoration(
                    hintText: "What's on your mind?",
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please write your thoughts.';
                    }

                    if (value.trim().length > 10000) {
                      return 'Thoughts cannot exceed 10000 characters.';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 24),
                _buildImageAttachment(),
                const SizedBox(height: 24),
                if (_isSaving && _uploadProgress != null) ...[
                  LinearProgressIndicator(
                    value: _uploadProgress,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _uploadProgress! >= 1.0
                        ? 'Saving journal entry...'
                        : 'Uploading image... ${(_uploadProgress! * 100).round()}%',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                ],
                ElevatedButton(
                  onPressed: _isSaving || _isPickingImage || _isRestoringDraft
                      ? null
                      : _saveEntry,
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isEditing ? 'Update Entry' : 'Save Entry'),
                ),
                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Your journal is private.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
