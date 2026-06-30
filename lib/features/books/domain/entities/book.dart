enum BookStatus {
  wantToRead,
  reading,
  finished;

  String get label {
    switch (this) {
      case BookStatus.wantToRead:
        return 'Want to Read';
      case BookStatus.reading:
        return 'Reading';
      case BookStatus.finished:
        return 'Finished';
    }
  }

  static BookStatus fromString(String? value) {
    switch (value) {
      case 'reading':
        return BookStatus.reading;
      case 'finished':
        return BookStatus.finished;
      default:
        return BookStatus.wantToRead;
    }
  }

  String toStorageString() {
    switch (this) {
      case BookStatus.wantToRead:
        return 'want_to_read';
      case BookStatus.reading:
        return 'reading';
      case BookStatus.finished:
        return 'finished';
    }
  }

  static BookStatus fromStorageString(String? value) {
    switch (value) {
      case 'reading':
        return BookStatus.reading;
      case 'finished':
        return BookStatus.finished;
      default:
        return BookStatus.wantToRead;
    }
  }
}

class Book {
  const Book({
    required this.id,
    required this.userId,
    required this.title,
    required this.author,
    required this.genre,
    this.description = '',
    this.status = BookStatus.wantToRead,
    this.rating,
    this.coverImage,
    this.reminderTime,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String title;
  final String author;
  final String genre;
  final String description;
  final BookStatus status;
  final int? rating;         // 1–5
  final String? coverImage;  // URL or storage path
  final DateTime? reminderTime;
  final DateTime createdAt;
  final DateTime updatedAt;

  Book copyWith({
    String? id,
    String? userId,
    String? title,
    String? author,
    String? genre,
    String? description,
    BookStatus? status,
    int? rating,
    String? coverImage,
    DateTime? reminderTime,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool clearCoverImage = false,
    bool clearReminderTime = false,
    bool clearRating = false,
  }) {
    return Book(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      author: author ?? this.author,
      genre: genre ?? this.genre,
      description: description ?? this.description,
      status: status ?? this.status,
      rating: clearRating ? null : (rating ?? this.rating),
      coverImage: clearCoverImage ? null : (coverImage ?? this.coverImage),
      reminderTime: clearReminderTime ? null : (reminderTime ?? this.reminderTime),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
