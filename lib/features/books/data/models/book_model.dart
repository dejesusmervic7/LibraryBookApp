import '../../domain/entities/book.dart';

class BookModel extends Book {
  const BookModel({
    required super.id,
    required super.userId,
    required super.title,
    required super.author,
    required super.genre,
    super.description,
    super.status,
    super.rating,
    super.coverImage,
    super.reminderTime,
    required super.createdAt,
    required super.updatedAt,
  });

  factory BookModel.fromJson(Map<String, dynamic> json) {
    return BookModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      author: json['author'] as String,
      genre: json['genre'] as String? ?? '',
      description: json['description'] as String? ?? '',
      status: BookStatus.fromStorageString(json['status'] as String?),
      rating: json['rating'] as int?,
      coverImage: json['cover_image'] as String?,
      reminderTime: json['reminder_time'] != null
          ? DateTime.parse(json['reminder_time'] as String).toLocal()
          : null,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      updatedAt: DateTime.parse(json['updated_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'user_id': userId,
      'title': title,
      'author': author,
      'genre': genre,
      'description': description,
      'status': status.toStorageString(),
      'rating': rating,
      'cover_image': coverImage,
      'reminder_time': reminderTime?.toUtc().toIso8601String(),
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'title': title,
      'author': author,
      'genre': genre,
      'description': description,
      'status': status.toStorageString(),
      'rating': rating,
      'cover_image': coverImage,
      'reminder_time': reminderTime?.toUtc().toIso8601String(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  factory BookModel.fromEntity(Book book) {
    return BookModel(
      id: book.id,
      userId: book.userId,
      title: book.title,
      author: book.author,
      genre: book.genre,
      description: book.description,
      status: book.status,
      rating: book.rating,
      coverImage: book.coverImage,
      reminderTime: book.reminderTime,
      createdAt: book.createdAt,
      updatedAt: book.updatedAt,
    );
  }
}
