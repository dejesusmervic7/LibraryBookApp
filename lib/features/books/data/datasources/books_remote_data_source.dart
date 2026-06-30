import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/sanitizers/input_sanitizer.dart';
import '../../../../core/utils/app_failure.dart';
import '../../../../core/utils/auth_debug_logger.dart';
import '../models/book_model.dart';

class BooksRemoteDataSource {
  const BooksRemoteDataSource(this._client);

  final SupabaseClient _client;

  String currentUserId() {
    final user = _client.auth.currentUser;
    if (user == null) {
      AuthDebugLogger.log('books currentUserId – no currentUser');
      throw AppFailure.authRequired;
    }
    return user.id;
  }

  Future<List<BookModel>> getBooks(String userId) async {
    AuthDebugLogger.log('books getBooks start user=$userId');
    try {
      final response = await _client
          .from(SupabaseConstants.booksTable)
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      AuthDebugLogger.log('books getBooks success count=${response.length}');
      return response
          .map<BookModel>(
            (json) => BookModel.fromJson(Map<String, dynamic>.from(json)),
          )
          .toList();
    } catch (error, stack) {
      AuthDebugLogger.logError('books getBooks', error, stack);
      if (AppFailure.isAuthError(error)) throw AppFailure.sessionExpired;
      rethrow;
    }
  }

  Future<BookModel> createBook(BookModel book) async {
    AuthDebugLogger.log('books createBook start');
    try {
      final response = await _client
          .from(SupabaseConstants.booksTable)
          .insert(book.toInsertJson())
          .select()
          .single();
      AuthDebugLogger.log('books createBook success');
      return BookModel.fromJson(Map<String, dynamic>.from(response));
    } catch (error, stack) {
      AuthDebugLogger.logError('books createBook', error, stack);
      if (AppFailure.isAuthError(error)) throw AppFailure.sessionExpired;
      rethrow;
    }
  }

  Future<BookModel> updateBook(BookModel book) async {
    AuthDebugLogger.log('books updateBook start id=${book.id}');
    try {
      final response = await _client
          .from(SupabaseConstants.booksTable)
          .update(book.toUpdateJson())
          .eq('id', book.id)
          .eq('user_id', book.userId)
          .select()
          .single();
      AuthDebugLogger.log('books updateBook success');
      return BookModel.fromJson(Map<String, dynamic>.from(response));
    } catch (error, stack) {
      AuthDebugLogger.logError('books updateBook', error, stack);
      if (AppFailure.isAuthError(error)) throw AppFailure.sessionExpired;
      rethrow;
    }
  }

  Future<void> deleteBook(String id) async {
    AuthDebugLogger.log('books deleteBook start id=$id');
    try {
      await _client
          .from(SupabaseConstants.booksTable)
          .delete()
          .eq('id', id)
          .eq('user_id', currentUserId());
      AuthDebugLogger.log('books deleteBook success');
    } catch (error, stack) {
      if (error is AppFailure) rethrow;
      AuthDebugLogger.logError('books deleteBook', error, stack);
      if (AppFailure.isAuthError(error)) throw AppFailure.sessionExpired;
      rethrow;
    }
  }

  Future<String> uploadCoverImage({
    required Uint8List bytes,
    required String fileName,
    required String userId,
  }) async {
    AuthDebugLogger.log('books uploadCoverImage start');
    try {
      final cleanName = InputSanitizer.sanitize(fileName)
          .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final path = '$userId/$cleanName';
      await _client.storage.from(SupabaseConstants.bookCoversStorage).uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(upsert: true),
          );
      AuthDebugLogger.log('books uploadCoverImage success');
      final dynamic publicUrl =
          _client.storage.from(SupabaseConstants.bookCoversStorage).getPublicUrl(path);
      if (publicUrl is String) return publicUrl;
      try {
        if (publicUrl is Map && publicUrl.containsKey('publicUrl')) {
          return publicUrl['publicUrl'] as String;
        }
      } catch (_) {}
      return publicUrl.toString();
    } catch (error, stack) {
      AuthDebugLogger.logError('books uploadCoverImage', error, stack);
      if (AppFailure.isAuthError(error)) throw AppFailure.sessionExpired;
      throw AppFailure.save;
    }
  }
}
