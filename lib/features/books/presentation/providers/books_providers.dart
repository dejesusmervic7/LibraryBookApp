import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/utils/auth_debug_logger.dart';
import '../../../../services/supabase_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../notifications/data/notification_service.dart';
import '../../data/datasources/books_remote_data_source.dart';
import '../../data/repositories/supabase_books_repository.dart';
import '../../domain/entities/book.dart';
import '../../domain/repositories/books_repository.dart';
import '../../domain/usecases/books_usecases.dart';

// ── Providers ──────────────────────────────────────────────────────────────

final booksRemoteDataSourceProvider = Provider<BooksRemoteDataSource>((ref) {
  return BooksRemoteDataSource(ref.watch(supabaseClientProvider));
});

final booksRepositoryProvider = Provider<BooksRepository>((ref) {
  return SupabaseBooksRepository(ref.watch(booksRemoteDataSourceProvider));
});

final getBooksProvider = Provider<GetBooks>((ref) {
  return GetBooks(ref.watch(booksRepositoryProvider));
});

final createBookProvider = Provider<CreateBook>((ref) {
  return CreateBook(ref.watch(booksRepositoryProvider));
});

final updateBookProvider = Provider<UpdateBook>((ref) {
  return UpdateBook(ref.watch(booksRepositoryProvider));
});

final deleteBookProvider = Provider<DeleteBook>((ref) {
  return DeleteBook(ref.watch(booksRepositoryProvider));
});

final uploadBookCoverProvider = Provider<UploadBookCover>((ref) {
  return UploadBookCover(ref.watch(booksRepositoryProvider));
});

final booksControllerProvider = StateNotifierProvider.autoDispose<
    BooksController, AsyncValue<BooksState>>((ref) {
  return BooksController(ref)..load();
});

// ── State ──────────────────────────────────────────────────────────────────

enum BookStatusFilter { all, wantToRead, reading, finished }

class BooksState {
  const BooksState({
    this.books = const [],
    this.searchQuery = '',
    this.statusFilter = BookStatusFilter.all,
  });

  final List<Book> books;
  final String searchQuery;
  final BookStatusFilter statusFilter;

  List<Book> get visibleBooks {
    final query = searchQuery.trim().toLowerCase();
    return books.where((book) {
      final matchesQuery = query.isEmpty ||
          book.title.toLowerCase().contains(query) ||
          book.author.toLowerCase().contains(query) ||
          book.genre.toLowerCase().contains(query);

      final matchesStatus = statusFilter == BookStatusFilter.all ||
          (statusFilter == BookStatusFilter.wantToRead &&
              book.status == BookStatus.wantToRead) ||
          (statusFilter == BookStatusFilter.reading &&
              book.status == BookStatus.reading) ||
          (statusFilter == BookStatusFilter.finished &&
              book.status == BookStatus.finished);

      return matchesQuery && matchesStatus;
    }).toList();
  }

  int get totalBooks => books.length;
  int get wantToReadBooks => books.where((b) => b.status == BookStatus.wantToRead).length;
  int get readingBooks => books.where((b) => b.status == BookStatus.reading).length;
  int get finishedBooks => books.where((b) => b.status == BookStatus.finished).length;

  BooksState copyWith({
    List<Book>? books,
    String? searchQuery,
    BookStatusFilter? statusFilter,
  }) {
    return BooksState(
      books: books ?? this.books,
      searchQuery: searchQuery ?? this.searchQuery,
      statusFilter: statusFilter ?? this.statusFilter,
    );
  }
}

// ── Controller ─────────────────────────────────────────────────────────────

class BooksController extends StateNotifier<AsyncValue<BooksState>> {
  BooksController(this._ref) : super(const AsyncValue.loading());

  final Ref _ref;
  static const _uuid = Uuid();

  BooksState get _current => state.value ?? const BooksState();

  Future<void> load() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final books = await _ref.read(getBooksProvider).call();
      return BooksState(books: books);
    });
  }

  void setSearchQuery(String query) {
    state = AsyncValue.data(_current.copyWith(searchQuery: query));
  }

  void setStatusFilter(BookStatusFilter filter) {
    state = AsyncValue.data(_current.copyWith(statusFilter: filter));
  }

  Future<void> save({
    String? id,
    required String title,
    required String author,
    required String genre,
    String description = '',
    BookStatus status = BookStatus.wantToRead,
    int? rating,
    String? coverImage,
    DateTime? reminderTime,
    DateTime? createdAt,
  }) async {
    state = await AsyncValue.guard(() async {
      final now = DateTime.now();
      final user = _ref.read(authRepositoryProvider).currentUser;
      if (user == null) throw StateError('User is not signed in.');

      final book = Book(
        id: id ?? _uuid.v4(),
        userId: user.id,
        title: title,
        author: author,
        genre: genre,
        description: description,
        status: status,
        rating: rating,
        coverImage: coverImage,
        reminderTime: reminderTime,
        createdAt: createdAt ?? now,
        updatedAt: now,
      );

      final saved = id == null
          ? await _ref.read(createBookProvider).call(book)
          : await _ref.read(updateBookProvider).call(book);

      // Schedule reading reminder (fire and forget — do not block save)
      final notifications = _ref.read(notificationServiceProvider);
      try {
        await notifications.scheduleBookReminder(saved);
      } catch (error, stack) {
        AuthDebugLogger.logError('books save scheduleBookReminder', error, stack);
      }

      final booksList = [..._current.books];
      final index = booksList.indexWhere((item) => item.id == saved.id);
      if (index == -1) {
        booksList.insert(0, saved);
      } else {
        booksList[index] = saved;
      }
      return _current.copyWith(books: booksList);
    });
  }

  Future<String> uploadCover({
    required List<int> bytes,
    required String fileName,
    required String userId,
  }) async {
    return _ref.read(uploadBookCoverProvider).call(
          bytes: bytes,
          fileName: fileName,
          userId: userId,
        );
  }

  Future<void> delete(String id) async {
    // Cancel any scheduled reminder first
    try {
      await _ref.read(notificationServiceProvider).cancelBookReminder(id);
    } catch (_) {}

    state = await AsyncValue.guard(() async {
      await _ref.read(deleteBookProvider).call(id);
      final booksList = _current.books.where((b) => b.id != id).toList();
      return _current.copyWith(books: booksList);
    });
  }
}
