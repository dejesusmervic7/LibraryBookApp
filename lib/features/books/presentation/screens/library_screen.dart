import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_failure.dart';
import '../../../../shared/widgets/app_error_view.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/skeleton_loader.dart';
import '../../domain/entities/book.dart';
import '../providers/books_providers.dart';
import '../widgets/book_card.dart';
import 'book_detail_screen.dart';
import 'book_editor_screen.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(booksControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Library'),
        actions: [
          IconButton(
            tooltip: 'Refresh library',
            onPressed: () => ref.read(booksControllerProvider.notifier).load(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-add-book',
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Book'),
      ),
      body: state.when(
        loading: () => const SkeletonLoader(itemCount: 5),
        error: (_, __) => AppErrorView(
          message: AppFailure.load.message,
          onRetry: () => ref.read(booksControllerProvider.notifier).load(),
        ),
        data: (booksState) => _LibraryContent(state: booksState),
      ),
    );
  }

  static Future<void> _openEditor(BuildContext context, {Book? book}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookEditorScreen(book: book),
      ),
    );
  }
}

// ── Main Content ─────────────────────────────────────────────────────────────

class _LibraryContent extends ConsumerWidget {
  const _LibraryContent({required this.state});

  final BooksState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(booksControllerProvider.notifier);
    final visibleBooks = state.visibleBooks;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: controller.load,
        child: CustomScrollView(
          slivers: [
            // Search + Filters
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              sliver: SliverToBoxAdapter(
                child: _SearchAndFilters(state: state),
              ),
            ),

            if (visibleBooks.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: state.books.isEmpty
                    ? EmptyState(
                        icon: Icons.library_books_rounded,
                        title: 'Your library is empty',
                        message:
                            'Tap the + button to add your first book.',
                        action: FilledButton.icon(
                          onPressed: () => LibraryScreen._openEditor(context),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add Book'),
                        ),
                      )
                    : const EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No books found',
                        message: 'Try a different search or filter.',
                      ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      if (index.isOdd) return const SizedBox(height: 10);
                      final book = visibleBooks[index ~/ 2];
                      return AnimatedOpacity(
                        opacity: 1.0,
                        duration: Duration(milliseconds: 300 + (index ~/ 2) * 60),
                        child: BookCard(
                          key: ValueKey(book.id),
                          book: book,
                          onTap: () => _openDetail(context, book),
                          onDelete: () => _confirmDelete(context, ref, book),
                        ),
                      );
                    },
                    childCount: visibleBooks.length * 2 - 1,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openDetail(BuildContext context, Book book) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, animation, __) => FadeTransition(
          opacity: animation,
          child: BookDetailScreen(book: book),
        ),
        transitionDuration: const Duration(milliseconds: 280),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Book book,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Remove book?'),
        content: Text('Remove "${book.title}" from your library?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonalIcon(
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(booksControllerProvider.notifier).delete(book.id);
    final asyncState = ref.read(booksControllerProvider);
    if (asyncState.hasError && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppFailure.delete.message)),
      );
    }
  }
}

// ── Search & Filters ──────────────────────────────────────────────────────────

class _SearchAndFilters extends ConsumerWidget {
  const _SearchAndFilters({required this.state});

  final BooksState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(booksControllerProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Search bar
        TextField(
          onChanged: controller.setSearchQuery,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            hintText: 'Search by title, author, genre…',
          ),
        ),
        const SizedBox(height: 12),
        // Filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChip(
                label: 'All',
                icon: Icons.library_books_rounded,
                selected: state.statusFilter == BookStatusFilter.all,
                onSelected: () => controller.setStatusFilter(BookStatusFilter.all),
                color: colorScheme.primary,
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: 'Reading',
                icon: Icons.auto_stories_rounded,
                selected: state.statusFilter == BookStatusFilter.reading,
                onSelected: () => controller.setStatusFilter(BookStatusFilter.reading),
                color: colorScheme.secondary,
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: 'Finished',
                icon: Icons.check_circle_rounded,
                selected: state.statusFilter == BookStatusFilter.finished,
                onSelected: () => controller.setStatusFilter(BookStatusFilter.finished),
                color: Colors.green.shade600,
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: 'Want to Read',
                icon: Icons.bookmark_rounded,
                selected: state.statusFilter == BookStatusFilter.wantToRead,
                onSelected: () =>
                    controller.setStatusFilter(BookStatusFilter.wantToRead),
                color: colorScheme.primary,
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onSelected,
    required this.color,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onSelected;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      child: FilterChip(
        selected: selected,
        avatar: Icon(
          icon,
          size: 16,
          color: selected ? Colors.white : color,
        ),
        label: Text(label),
        onSelected: (_) => onSelected(),
        selectedColor: color,
        labelStyle: TextStyle(
          color: selected ? Colors.white : null,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        ),
        showCheckmark: false,
      ),
    );
  }
}
