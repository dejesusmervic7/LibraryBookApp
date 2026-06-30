import '../entities/book.dart';

abstract class BooksRepository {
  Future<List<Book>> getBooks();
  Future<Book> createBook(Book book);
  Future<Book> updateBook(Book book);
  Future<void> deleteBook(String id);
  Future<String> uploadCoverImage({
    required List<int> bytes,
    required String fileName,
    required String userId,
  });
}
