import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_failure.dart';
import '../../../../shared/widgets/app_error_view.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/skeleton_loader.dart';
import '../../../books/domain/entities/book.dart';
import '../../../books/presentation/providers/books_providers.dart';
import '../../../books/presentation/screens/book_editor_screen.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../widgets/dashboard_stat_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(booksControllerProvider);
    return Scaffold(
      body: state.when(
        loading: () => const SkeletonLoader(itemCount: 4),
        error: (_, __) => AppErrorView(
          message: AppFailure.load.message,
          onRetry: () => ref.read(booksControllerProvider.notifier).load(),
        ),
        data: (booksState) => _DashboardContent(state: booksState),
      ),
    );
  }
}

// ── Content ───────────────────────────────────────────────────────────────────

class _DashboardContent extends ConsumerWidget {
  const _DashboardContent({required this.state});

  final BooksState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final profileAsync = ref.watch(profileControllerProvider);

    final userName = profileAsync.valueOrNull?.fullName;
    final now = DateTime.now();
    final hour = now.hour;
    String greeting;
    if (hour < 12) {
      greeting = 'Good morning';
    } else if (hour < 17) {
      greeting = 'Good afternoon';
    } else {
      greeting = 'Good evening';
    }

    // Books currently reading
    final currentlyReading = state.books
        .where((b) => b.status == BookStatus.reading)
        .take(3)
        .toList();

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: ref.read(booksControllerProvider.notifier).load,
        child: CustomScrollView(
          slivers: [
            // ── Greeting Header ───────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$greeting,',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            userName != null && userName.isNotEmpty
                                ? userName.split(' ').first
                                : 'Reader',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Avatar
                    GestureDetector(
                      onTap: () {
                        // Navigate to profile (index 2 in shell)
                      },
                      child: CircleAvatar(
                        radius: 24,
                        backgroundColor: colorScheme.primaryContainer,
                        backgroundImage:
                            profileAsync.valueOrNull?.avatarUrl != null &&
                                    profileAsync.valueOrNull!.avatarUrl!.isNotEmpty
                                ? NetworkImage(profileAsync.valueOrNull!.avatarUrl!)
                                : null,
                        child:
                            profileAsync.valueOrNull?.avatarUrl == null ||
                                    profileAsync.valueOrNull!.avatarUrl!.isEmpty
                                ? Icon(Icons.person_rounded,
                                    color: colorScheme.onPrimaryContainer)
                                : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Stats Cards ───────────────────────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              sliver: SliverToBoxAdapter(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 600;
                    return GridView.count(
                      crossAxisCount: isWide ? 4 : 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: isWide ? 1.6 : 1.3,
                      children: [
                        DashboardStatCard(
                          icon: Icons.library_books_rounded,
                          label: 'Total Books',
                          value: '${state.totalBooks}',
                          accentColor: colorScheme.primary,
                        ),
                        DashboardStatCard(
                          icon: Icons.auto_stories_rounded,
                          label: 'Reading',
                          value: '${state.readingBooks}',
                          accentColor: colorScheme.secondary,
                        ),
                        DashboardStatCard(
                          icon: Icons.check_circle_rounded,
                          label: 'Finished',
                          value: '${state.finishedBooks}',
                          accentColor: Colors.green.shade600,
                        ),
                        DashboardStatCard(
                          icon: Icons.bookmark_rounded,
                          label: 'Want to Read',
                          value: '${state.wantToReadBooks}',
                          accentColor: Colors.deepPurple.shade400,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),

            // ── Empty state or Currently Reading ─────────────────────────────
            if (state.books.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.library_books_rounded,
                  title: 'Your library is empty',
                  message: 'Start building your reading list!',
                  action: FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                          builder: (_) => const BookEditorScreen()),
                    ),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add Book'),
                  ),
                ),
              )
            else ...[
              // Currently Reading Section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Currently Reading',
                        style: theme.textTheme.titleLarge,
                      ),
                      Text(
                        '${state.readingBooks} book${state.readingBooks != 1 ? 's' : ''}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (currentlyReading.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.auto_stories_rounded,
                                color: colorScheme.onSurfaceVariant),
                            const SizedBox(width: 12),
                            Text(
                              'No books currently being read.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final book = currentlyReading[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _CurrentlyReadingTile(book: book),
                        );
                      },
                      childCount: currentlyReading.length,
                    ),
                  ),
                ),

              // Reading progress summary
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                  child: Text(
                    'Reading Progress',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 48),
                sliver: SliverToBoxAdapter(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Finished',
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                state.totalBooks == 0
                                    ? '—'
                                    : '${((state.finishedBooks / state.totalBooks) * 100).round()}%',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green.shade600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: state.totalBooks == 0
                                  ? 0
                                  : state.finishedBooks / state.totalBooks,
                              minHeight: 12,
                              color: Colors.green.shade500,
                              backgroundColor:
                                  Colors.green.shade100.withOpacity(0.4),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${state.finishedBooks} of ${state.totalBooks} books finished',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CurrentlyReadingTile extends StatelessWidget {
  const _CurrentlyReadingTile({required this.book});
  final Book book;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasCover = book.coverImage != null && book.coverImage!.isNotEmpty;

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 44,
            height: 60,
            child: hasCover
                ? Image.network(book.coverImage!, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: colorScheme.primaryContainer,
                      child: Icon(Icons.menu_book_rounded,
                          color: colorScheme.onPrimaryContainer, size: 24),
                    ))
                : Container(
                    color: colorScheme.primaryContainer,
                    child: Icon(Icons.menu_book_rounded,
                        color: colorScheme.onPrimaryContainer, size: 24),
                  ),
          ),
        ),
        title: Text(
          book.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          book.author,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: colorScheme.onSurfaceVariant),
        ),
        trailing: Icon(
          Icons.auto_stories_rounded,
          color: colorScheme.secondary,
          size: 20,
        ),
      ),
    );
  }
}
