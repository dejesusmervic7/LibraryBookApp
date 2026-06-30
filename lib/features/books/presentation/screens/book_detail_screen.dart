import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/app_failure.dart';
import '../../domain/entities/book.dart';
import '../providers/books_providers.dart';
import 'book_editor_screen.dart';

class BookDetailScreen extends ConsumerWidget {
  const BookDetailScreen({super.key, required this.book});

  final Book book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the controller to reflect updates (e.g. after editing)
    final booksAsync = ref.watch(booksControllerProvider);
    final latestBook = booksAsync.valueOrNull?.books.firstWhere(
          (b) => b.id == book.id,
          orElse: () => book,
        ) ??
        book;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasCover =
        latestBook.coverImage != null && latestBook.coverImage!.isNotEmpty;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── Hero App Bar with Cover ─────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 320,
            pinned: true,
            backgroundColor: colorScheme.surface,
            foregroundColor: colorScheme.onSurface,
            flexibleSpace: FlexibleSpaceBar(
              background: hasCover
                  ? Hero(
                      tag: 'book-cover-${latestBook.id}',
                      child: Image.network(
                        latestBook.coverImage!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            _CoverPlaceholder(colorScheme: colorScheme),
                      ),
                    )
                  : Hero(
                      tag: 'book-cover-${latestBook.id}',
                      child: _CoverPlaceholder(colorScheme: colorScheme),
                    ),
            ),
            actions: [
              // Edit button in app bar
              IconButton(
                tooltip: 'Edit book',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => BookEditorScreen(book: latestBook),
                    ),
                  );
                },
                icon: const Icon(Icons.edit_rounded),
              ),
              // Delete button
              IconButton(
                tooltip: 'Remove book',
                onPressed: () => _confirmDelete(context, ref, latestBook),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),

          // ── Book Content ────────────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 48),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Status + Rating row
                Row(
                  children: [
                    _StatusBadgeLarge(status: latestBook.status),
                    const Spacer(),
                    if (latestBook.rating != null)
                      Row(
                        children: [
                          ...List.generate(
                            5,
                            (i) => Icon(
                              i < latestBook.rating!
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 20,
                              color: Colors.amber.shade600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${latestBook.rating}/5',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // Title
                Text(
                  latestBook.title,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),

                // Author
                Row(
                  children: [
                    Icon(Icons.person_outline_rounded,
                        size: 18, color: colorScheme.onSurfaceVariant),
                    const SizedBox(width: 6),
                    Text(
                      latestBook.author,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Genre chip
                Wrap(
                  children: [
                    Chip(
                      avatar: Icon(Icons.category_outlined,
                          size: 16, color: colorScheme.primary),
                      label: Text(latestBook.genre),
                      backgroundColor: colorScheme.primaryContainer,
                      side: BorderSide.none,
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Description
                if (latestBook.description.isNotEmpty) ...[
                  Text(
                    'Description',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    latestBook.description,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      height: 1.6,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Metadata
                const Divider(),
                const SizedBox(height: 12),
                _MetaRow(
                  icon: Icons.calendar_today_outlined,
                  label: 'Added',
                  value: DateFormat('MMM d, yyyy').format(latestBook.createdAt),
                ),
                if (latestBook.reminderTime != null) ...[
                  const SizedBox(height: 8),
                  _MetaRow(
                    icon: Icons.notifications_active_rounded,
                    label: 'Reading Reminder',
                    value: DateFormat('EEE, MMM d, y • h:mm a')
                        .format(latestBook.reminderTime!.toLocal()),
                    valueColor: Colors.amber.shade700,
                  ),
                ],
                const SizedBox(height: 24),

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  BookEditorScreen(book: latestBook),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit_rounded),
                        label: const Text('Edit'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () =>
                            _confirmDelete(context, ref, latestBook),
                        style: FilledButton.styleFrom(
                          backgroundColor: colorScheme.errorContainer,
                          foregroundColor: colorScheme.onErrorContainer,
                        ),
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('Remove'),
                      ),
                    ),
                  ],
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, Book b) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Remove book?'),
        content: Text('Remove "${b.title}" from your library?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonalIcon(
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(booksControllerProvider.notifier).delete(b.id);
    final asyncState = ref.read(booksControllerProvider);
    if (asyncState.hasError && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppFailure.delete.message)),
      );
      return;
    }
    if (context.mounted) Navigator.of(context).pop();
  }
}

class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder({required this.colorScheme});
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: colorScheme.primaryContainer,
      child: Center(
        child: Icon(
          Icons.menu_book_rounded,
          size: 80,
          color: colorScheme.onPrimaryContainer.withOpacity(0.5),
        ),
      ),
    );
  }
}

class _StatusBadgeLarge extends StatelessWidget {
  const _StatusBadgeLarge({required this.status});
  final BookStatus status;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    Color color;
    IconData icon;
    switch (status) {
      case BookStatus.reading:
        color = colorScheme.secondary;
        icon = Icons.auto_stories_rounded;
      case BookStatus.finished:
        color = Colors.green.shade600;
        icon = Icons.check_circle_rounded;
      case BookStatus.wantToRead:
        color = colorScheme.primary;
        icon = Icons.bookmark_outline_rounded;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            status.label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 16, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
        ),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? colorScheme.onSurface,
                ),
          ),
        ),
      ],
    );
  }
}
