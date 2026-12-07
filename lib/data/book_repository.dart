import 'app_database.dart';
import 'models.dart';

/// BookDao + BookRepository
class BookRepository {
  Future<List<BookEntity>> getAll() async {
    final db = await AppDatabase.instance;
    final rows = await db.query('books_table', orderBy: 'name ASC');
    return rows.map(BookEntity.fromMap).toList();
  }

  Future<BookEntity?> getBookById(int id) async {
    final db = await AppDatabase.instance;
    final rows = await db.query('books_table', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : BookEntity.fromMap(rows.first);
  }

  Future<void> insert(BookEntity book) async {
    final db = await AppDatabase.instance;
    await db.insert('books_table', book.toMap());
  }

  Future<void> updateBook(BookEntity book) async {
    final db = await AppDatabase.instance;
    await db.update('books_table', book.toMap(), where: 'id = ?', whereArgs: [book.id]);
  }

  Future<void> delete(BookEntity book) async {
    final db = await AppDatabase.instance;
    await db.delete('books_table', where: 'id = ?', whereArgs: [book.id]);
  }

  Future<void> updateNotes(int bookId, String notes) async {
    final db = await AppDatabase.instance;
    await db.update('books_table', {'notes': notes}, where: 'id = ?', whereArgs: [bookId]);
  }

  Future<void> updateReaderState(int bookId, String mode, int scrollOffset) async {
    final db = await AppDatabase.instance;
    await db.update('books_table', {'lastReadMode': mode, 'lastTextScrollOffset': scrollOffset},
        where: 'id = ?', whereArgs: [bookId]);
  }

  Future<int> getFavoritesCount() async {
    final db = await AppDatabase.instance;
    final r = await db.rawQuery('SELECT COUNT(*) AS c FROM books_table WHERE isFavorite = 1');
    return (r.first['c'] as int?) ?? 0;
  }
}
