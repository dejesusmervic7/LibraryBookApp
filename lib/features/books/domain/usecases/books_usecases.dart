import '../entities/book.dart';
import '../repositories/books_repository.dart';

class GetBooks {
  const GetBooks(this._repository);
  final BooksRepository _repository;
  Future<List<Book>> call() => _repository.getBooks();
}

class CreateBook {
  const CreateBook(this._repository);
  final BooksRepository _repository;
  Future<Book> call(Book book) => _repository.createBook(book);
}

class UpdateBook {
  const UpdateBook(this._repository);
  final BooksRepository _repository;
  Future<Book> call(Book book) => _repository.updateBook(book);
}

class DeleteBook {
  const DeleteBook(this._repository);
  final BooksRepository _repository;
  Future<void> call(String id) => _repository.deleteBook(id);
}

class UploadBookCover {
  const UploadBookCover(this._repository);
  final BooksRepository _repository;
  Future<String> call({
    required List<int> bytes,
    required String fileName,
    required String userId,
  }) =>
      _repository.uploadCoverImage(
        bytes: bytes,
        fileName: fileName,
        userId: userId,
      );
}
