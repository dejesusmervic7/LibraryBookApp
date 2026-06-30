import 'dart:typed_data';

import '../../../../core/sanitizers/input_sanitizer.dart';
import '../../../../core/utils/app_failure.dart';
import '../../../../core/utils/auth_debug_logger.dart';
import '../../domain/entities/book.dart';
import '../../domain/repositories/books_repository.dart';
import '../datasources/books_remote_data_source.dart';
import '../models/book_model.dart';

class SupabaseBooksRepository implements BooksRepository {
  const SupabaseBooksRepository(this._remoteDataSource);

  final BooksRemoteDataSource _remoteDataSource;

  @override
  Future<List<Book>> getBooks() async {
    try {
      final userId = _remoteDataSource.currentUserId();
      return await _remoteDataSource.getBooks(userId);
    } on AppFailure {
      rethrow;
    } catch (error, stack) {
      AuthDebugLogger.logError('repo getBooks', error, stack);
      throw AppFailure.load;
    }
  }

  @override
  Future<Book> createBook(Book book) async {
    try {
      final sanitized = book.copyWith(
        title: InputSanitizer.sanitize(book.title),
        author: InputSanitizer.sanitize(book.author),
        genre: InputSanitizer.sanitize(book.genre),
        description: InputSanitizer.sanitize(book.description),
      );
      return await _remoteDataSource.createBook(BookModel.fromEntity(sanitized));
    } on AppFailure {
      rethrow;
    } catch (error, stack) {
      AuthDebugLogger.logError('repo createBook', error, stack);
      throw AppFailure.save;
    }
  }

  @override
  Future<Book> updateBook(Book book) async {
    try {
      final sanitized = book.copyWith(
        title: InputSanitizer.sanitize(book.title),
        author: InputSanitizer.sanitize(book.author),
        genre: InputSanitizer.sanitize(book.genre),
        description: InputSanitizer.sanitize(book.description),
      );
      return await _remoteDataSource.updateBook(BookModel.fromEntity(sanitized));
    } on AppFailure {
      rethrow;
    } catch (error, stack) {
      AuthDebugLogger.logError('repo updateBook', error, stack);
      throw AppFailure.save;
    }
  }

  @override
  Future<void> deleteBook(String id) async {
    try {
      await _remoteDataSource.deleteBook(id);
    } on AppFailure {
      rethrow;
    } catch (error, stack) {
      AuthDebugLogger.logError('repo deleteBook', error, stack);
      throw AppFailure.delete;
    }
  }

  @override
  Future<String> uploadCoverImage({
    required List<int> bytes,
    required String fileName,
    required String userId,
  }) async {
    try {
      return await _remoteDataSource.uploadCoverImage(
        bytes: Uint8List.fromList(bytes),
        fileName: fileName,
        userId: userId,
      );
    } on AppFailure {
      rethrow;
    } catch (error, stack) {
      AuthDebugLogger.logError('repo uploadCoverImage', error, stack);
      throw AppFailure.save;
    }
  }
}
