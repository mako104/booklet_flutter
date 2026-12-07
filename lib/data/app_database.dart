import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Аналог Room AppDatabase ("compot_database").
class AppDatabase {
  AppDatabase._();
  static Database? _db;

  static Future<Database> get instance async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'compot_database');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE books_table (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            author TEXT NOT NULL,
            description TEXT NOT NULL,
            fileUri TEXT NOT NULL,
            coverImageUri TEXT,
            isFavorite INTEGER NOT NULL DEFAULT 0,
            status TEXT NOT NULL DEFAULT 'NOT_STARTED',
            internalPath TEXT,
            lastReadMode TEXT NOT NULL DEFAULT 'PDF',
            lastTextScrollOffset INTEGER NOT NULL DEFAULT 0,
            lastReadPage INTEGER NOT NULL DEFAULT 0,
            coverImagePath TEXT,
            isHorizontal INTEGER NOT NULL DEFAULT 0,
            tag TEXT NOT NULL DEFAULT 'Хобби',
            notes TEXT NOT NULL DEFAULT ''
          )''');
        await db.execute('''
          CREATE TABLE users (
            uid TEXT PRIMARY KEY NOT NULL,
            email TEXT NOT NULL,
            nickname TEXT NOT NULL,
            description TEXT NOT NULL,
            favoriteGenre TEXT NOT NULL,
            photoUri TEXT
          )''');
      },
    );
    return _db!;
  }
}
