import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../core/sanitizers/input_sanitizer.dart';
import '../../../../core/utils/app_failure.dart';
import '../../../../core/validators/book_validators.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/book.dart';
import '../providers/books_providers.dart';
import '../widgets/book_card.dart';

class BookEditorScreen extends ConsumerStatefulWidget {
  const BookEditorScreen({super.key, this.book});

  final Book? book;

  @override
  ConsumerState<BookEditorScreen> createState() => _BookEditorScreenState();
}

class _BookEditorScreenState extends ConsumerState<BookEditorScreen> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _authorCtrl;
  late final TextEditingController _genreCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _coverUrlCtrl;

  BookStatus _status = BookStatus.wantToRead;
  int? _rating;
  String? _coverImage; // URL string (from paste or uploaded)
  bool _hasReminder = false;
  DateTime? _reminderTime;
  bool _saving = false;
  bool _uploadingCover = false;

  @override
  void initState() {
    super.initState();
    final b = widget.book;
    _titleCtrl = TextEditingController(text: b?.title ?? '');
    _authorCtrl = TextEditingController(text: b?.author ?? '');
    _genreCtrl = TextEditingController(text: b?.genre ?? '');
    _descCtrl = TextEditingController(text: b?.description ?? '');
    _coverUrlCtrl = TextEditingController();

    if (b != null) {
      _status = b.status;
      _rating = b.rating;
      _coverImage = b.coverImage;
      if (b.reminderTime != null) {
        _hasReminder = true;
        _reminderTime = b.reminderTime;
      } else {
        _reminderTime = DateTime.now().add(const Duration(hours: 1));
      }
    } else {
      _reminderTime = DateTime.now().add(const Duration(hours: 1));
    }

    for (final c in [_titleCtrl, _authorCtrl, _genreCtrl, _descCtrl]) {
      c.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    for (final c in [_titleCtrl, _authorCtrl, _genreCtrl, _descCtrl, _coverUrlCtrl]) {
      c.removeListener(_onChanged);
      c.dispose();
    }
    super.dispose();
  }

  void _onChanged() => setState(() {});

  bool get _canSave =>
      BookValidators.canSave(
        title: _titleCtrl.text,
        author: _authorCtrl.text,
        genre: _genreCtrl.text,
        description: _descCtrl.text,
        rating: _rating,
      ) &&
      !_saving;

  Future<void> _pickCoverFromGallery() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (image == null || !mounted) return;
    setState(() => _uploadingCover = true);

    try {
      final bytes = await image.readAsBytes();
      final user = ref.read(authRepositoryProvider).currentUser;
      if (user == null) throw AppFailure.authRequired;

      final url = await ref.read(booksControllerProvider.notifier).uploadCover(
            bytes: bytes,
            fileName: image.name,
            userId: user.id,
          );
      setState(() {
        _coverImage = url;
        _coverUrlCtrl.text = '';
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppFailure.save.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingCover = false);
    }
  }

  void _applyCoverUrl() {
    final url = _coverUrlCtrl.text.trim();
    if (url.isNotEmpty) {
      setState(() {
        _coverImage = url;
        _coverUrlCtrl.clear();
      });
    }
  }

  Future<void> _pickReminderTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _reminderTime ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_reminderTime ?? DateTime.now()),
    );
    if (pickedTime == null) return;
    setState(() {
      _reminderTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    await ref.read(booksControllerProvider.notifier).save(
          id: widget.book?.id,
          title: InputSanitizer.sanitize(_titleCtrl.text),
          author: InputSanitizer.sanitize(_authorCtrl.text),
          genre: InputSanitizer.sanitize(_genreCtrl.text),
          description: InputSanitizer.sanitize(_descCtrl.text),
          status: _status,
          rating: _rating,
          coverImage: _coverImage,
          reminderTime: _hasReminder ? _reminderTime : null,
          createdAt: widget.book?.createdAt,
        );

    final asyncState = ref.read(booksControllerProvider);
    if (!mounted) return;
    setState(() => _saving = false);

    if (asyncState.hasError) {
      messenger.showSnackBar(
        SnackBar(content: Text(AppFailure.save.message)),
      );
      return;
    }
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isEditing = widget.book != null;

    final titleVal = BookValidators.title(_titleCtrl.text);
    final authorVal = BookValidators.author(_authorCtrl.text);
    final genreVal = BookValidators.genre(_genreCtrl.text);
    final descVal = BookValidators.description(_descCtrl.text);

    final formattedReminder = _reminderTime != null
        ? DateFormat('EEE, MMM d, y • h:mm a').format(_reminderTime!.toLocal())
        : 'Not set';

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Book' : 'Add Book'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.icon(
              onPressed: _canSave ? _save : null,
              icon: _saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.check_rounded),
              label: const Text('Save'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
              children: [
                // ── Cover Preview ────────────────────────────────────────────
                _CoverSection(
                  coverImage: _coverImage,
                  uploading: _uploadingCover,
                  onPickGallery: _pickCoverFromGallery,
                  onApplyUrl: _applyCoverUrl,
                  coverUrlCtrl: _coverUrlCtrl,
                  onRemoveCover: () => setState(() => _coverImage = null),
                ),
                const SizedBox(height: 20),

                // ── Core Fields ──────────────────────────────────────────────
                _SectionHeader(label: 'Book Details'),
                const SizedBox(height: 12),

                TextField(
                  controller: _titleCtrl,
                  textInputAction: TextInputAction.next,
                  maxLength: BookValidators.maxTitleLength,
                  decoration: InputDecoration(
                    labelText: 'Title *',
                    prefixIcon: const Icon(Icons.title_rounded),
                    errorText: _titleCtrl.text.isEmpty ? null : (titleVal.isValid ? null : titleVal.error),
                  ),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: _authorCtrl,
                  textInputAction: TextInputAction.next,
                  maxLength: BookValidators.maxAuthorLength,
                  decoration: InputDecoration(
                    labelText: 'Author *',
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                    errorText: _authorCtrl.text.isEmpty ? null : (authorVal.isValid ? null : authorVal.error),
                  ),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: _genreCtrl,
                  textInputAction: TextInputAction.next,
                  maxLength: BookValidators.maxGenreLength,
                  decoration: InputDecoration(
                    labelText: 'Genre *',
                    prefixIcon: const Icon(Icons.category_outlined),
                    errorText: _genreCtrl.text.isEmpty ? null : (genreVal.isValid ? null : genreVal.error),
                  ),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: _descCtrl,
                  minLines: 3,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  maxLength: BookValidators.maxDescriptionLength,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    alignLabelWithHint: true,
                    prefixIcon: const Icon(Icons.notes_rounded),
                    errorText: descVal.isValid ? null : descVal.error,
                  ),
                ),
                const SizedBox(height: 24),

                // ── Reading Status ────────────────────────────────────────────
                _SectionHeader(label: 'Reading Status'),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<BookStatus>(
                        value: _status,
                        isExpanded: true,
                        borderRadius: BorderRadius.circular(12),
                        items: BookStatus.values.map((s) {
                          return DropdownMenuItem(
                            value: s,
                            child: Row(
                              children: [
                                Icon(
                                  _statusIcon(s),
                                  size: 20,
                                  color: _statusColor(s, colorScheme),
                                ),
                                const SizedBox(width: 12),
                                Text(s.label),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) setState(() => _status = value);
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // ── Rating ────────────────────────────────────────────────────
                _SectionHeader(label: 'Your Rating'),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            StarRatingPicker(
                              rating: _rating,
                              onRatingChanged: (r) {
                                setState(() {
                                  // Tap same star again to clear rating
                                  _rating = _rating == r ? null : r;
                                });
                              },
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _rating != null ? '$_rating / 5' : 'No rating',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        if (_rating != null) ...[
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => setState(() => _rating = null),
                            child: const Text('Clear rating'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // ── Reading Reminder ──────────────────────────────────────────
                _SectionHeader(label: 'Reading Reminder'),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      children: [
                        SwitchListTile(
                          title: const Text('Set Reading Reminder'),
                          subtitle: const Text(
                              'Get a notification to continue reading.'),
                          value: _hasReminder,
                          secondary: Icon(
                            Icons.notifications_active_rounded,
                            color: _hasReminder
                                ? Colors.amber.shade700
                                : colorScheme.onSurfaceVariant,
                          ),
                          onChanged: (val) {
                            setState(() {
                              _hasReminder = val;
                              if (val && _reminderTime == null) {
                                _reminderTime =
                                    DateTime.now().add(const Duration(hours: 1));
                              }
                            });
                          },
                        ),
                        if (_hasReminder) ...[
                          const Divider(height: 1),
                          ListTile(
                            leading:
                                const Icon(Icons.alarm_on_rounded),
                            title: const Text('Reminder Time'),
                            subtitle: Text(formattedReminder),
                            trailing: TextButton.icon(
                              onPressed: _pickReminderTime,
                              icon: const Icon(Icons.edit_notifications_rounded,
                                  size: 18),
                              label: const Text('Change'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _statusIcon(BookStatus s) {
    switch (s) {
      case BookStatus.wantToRead:
        return Icons.bookmark_outline_rounded;
      case BookStatus.reading:
        return Icons.auto_stories_rounded;
      case BookStatus.finished:
        return Icons.check_circle_rounded;
    }
  }

  Color _statusColor(BookStatus s, ColorScheme cs) {
    switch (s) {
      case BookStatus.wantToRead:
        return cs.primary;
      case BookStatus.reading:
        return cs.secondary;
      case BookStatus.finished:
        return Colors.green.shade600;
    }
  }
}

// ── Cover Section ─────────────────────────────────────────────────────────────

class _CoverSection extends StatelessWidget {
  const _CoverSection({
    required this.coverImage,
    required this.uploading,
    required this.onPickGallery,
    required this.onApplyUrl,
    required this.coverUrlCtrl,
    required this.onRemoveCover,
  });

  final String? coverImage;
  final bool uploading;
  final VoidCallback onPickGallery;
  final VoidCallback onApplyUrl;
  final TextEditingController coverUrlCtrl;
  final VoidCallback onRemoveCover;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasCover = coverImage != null && coverImage!.isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeader(label: 'Cover Image'),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Preview
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 80,
                    height: 116,
                    child: uploading
                        ? Container(
                            color: colorScheme.primaryContainer,
                            child: const Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : hasCover
                            ? Image.network(
                                coverImage!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    _PlaceholderBox(colorScheme: colorScheme),
                              )
                            : _PlaceholderBox(colorScheme: colorScheme),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OutlinedButton.icon(
                        onPressed: uploading ? null : onPickGallery,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Pick from Gallery'),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: coverUrlCtrl,
                              decoration: const InputDecoration(
                                hintText: 'Paste image URL…',
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton.filled(
                            onPressed: onApplyUrl,
                            icon: const Icon(Icons.link_rounded, size: 20),
                            tooltip: 'Apply URL',
                          ),
                        ],
                      ),
                      if (hasCover) ...[
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: onRemoveCover,
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('Remove cover'),
                          style: TextButton.styleFrom(
                              foregroundColor: colorScheme.error),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceholderBox extends StatelessWidget {
  const _PlaceholderBox({required this.colorScheme});
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: colorScheme.primaryContainer,
      child: Center(
        child: Icon(
          Icons.menu_book_rounded,
          size: 32,
          color: colorScheme.onPrimaryContainer,
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
    );
  }
}
