import 'package:flutter/material.dart';

enum BookTag {
  work('Работа'),
  university('Универ'),
  hobby('Хобби');

  final String displayName;
  const BookTag(this.displayName);

  static BookTag fromDisplayName(String? name) =>
      BookTag.values.firstWhere((t) => t.displayName == name, orElse: () => BookTag.hobby);
}

enum ReadingStatus {
  notStarted('NOT_STARTED', 'Не начато', Icons.play_circle_outline),
  inProgress('IN_PROGRESS', 'В процессе', Icons.hourglass_top),
  completed('COMPLETED', 'Завершено', Icons.check_circle);

  final String dbName;
  final String displayName;
  final IconData icon;
  const ReadingStatus(this.dbName, this.displayName, this.icon);

  static ReadingStatus fromDb(String? v) =>
      ReadingStatus.values.firstWhere((s) => s.dbName == v, orElse: () => ReadingStatus.notStarted);
}

enum ReaderMode { pdf, text }

class BookEntity {
  final int id;
  final String name;
  final String author;
  final String description;
  final String fileUri;
  final String? coverImageUri;
  final bool isFavorite;
  final ReadingStatus status;
  final String? internalPath;
  final String lastReadMode; // "PDF" | "TEXT"
  final int lastTextScrollOffset;
  final int lastReadPage;
  final String? coverImagePath;
  final bool isHorizontal;
  final BookTag tag;
  final String notes;

  const BookEntity({
    this.id = 0,
    required this.name,
    required this.author,
    required this.description,
    required this.fileUri,
    required this.coverImageUri,
    this.isFavorite = false,
    this.status = ReadingStatus.notStarted,
    required this.internalPath,
    this.lastReadMode = 'PDF',
    this.lastTextScrollOffset = 0,
    this.lastReadPage = 0,
    this.coverImagePath,
    this.isHorizontal = false,
    this.tag = BookTag.hobby,
    this.notes = '',
  });

  BookEntity copyWith({
    String? name,
    String? author,
    String? description,
    bool? isFavorite,
    ReadingStatus? status,
    String? lastReadMode,
    int? lastTextScrollOffset,
    int? lastReadPage,
    bool? isHorizontal,
    BookTag? tag,
    String? notes,
  }) =>
      BookEntity(
        id: id,
        name: name ?? this.name,
        author: author ?? this.author,
        description: description ?? this.description,
        fileUri: fileUri,
        coverImageUri: coverImageUri,
        isFavorite: isFavorite ?? this.isFavorite,
        status: status ?? this.status,
        internalPath: internalPath,
        lastReadMode: lastReadMode ?? this.lastReadMode,
        lastTextScrollOffset: lastTextScrollOffset ?? this.lastTextScrollOffset,
        lastReadPage: lastReadPage ?? this.lastReadPage,
        coverImagePath: coverImagePath,
        isHorizontal: isHorizontal ?? this.isHorizontal,
        tag: tag ?? this.tag,
        notes: notes ?? this.notes,
      );

  Map<String, Object?> toMap() => {
        if (id != 0) 'id': id,
        'name': name,
        'author': author,
        'description': description,
        'fileUri': fileUri,
        'coverImageUri': coverImageUri,
        'isFavorite': isFavorite ? 1 : 0,
        'status': status.dbName,
        'internalPath': internalPath,
        'lastReadMode': lastReadMode,
        'lastTextScrollOffset': lastTextScrollOffset,
        'lastReadPage': lastReadPage,
        'coverImagePath': coverImagePath,
        'isHorizontal': isHorizontal ? 1 : 0,
        'tag': tag.displayName,
        'notes': notes,
      };

  factory BookEntity.fromMap(Map<String, Object?> m) => BookEntity(
        id: m['id'] as int,
        name: m['name'] as String,
        author: m['author'] as String,
        description: m['description'] as String,
        fileUri: m['fileUri'] as String,
        coverImageUri: m['coverImageUri'] as String?,
        isFavorite: (m['isFavorite'] as int) == 1,
        status: ReadingStatus.fromDb(m['status'] as String?),
        internalPath: m['internalPath'] as String?,
        lastReadMode: m['lastReadMode'] as String,
        lastTextScrollOffset: m['lastTextScrollOffset'] as int,
        lastReadPage: m['lastReadPage'] as int,
        coverImagePath: m['coverImagePath'] as String?,
        isHorizontal: (m['isHorizontal'] as int) == 1,
        tag: BookTag.fromDisplayName(m['tag'] as String?),
        notes: m['notes'] as String,
      );
}

class UserEntity {
  final String uid;
  final String email;
  final String nickname;
  final String description;
  final String favoriteGenre;
  final String? photoUri;

  const UserEntity({
    this.uid = '',
    this.email = '',
    this.nickname = '',
    this.description = '',
    this.favoriteGenre = '',
    this.photoUri,
  });

  UserEntity copyWith({
    String? nickname,
    String? description,
    String? favoriteGenre,
    String? photoUri,
    bool clearPhoto = false,
  }) =>
      UserEntity(
        uid: uid,
        email: email,
        nickname: nickname ?? this.nickname,
        description: description ?? this.description,
        favoriteGenre: favoriteGenre ?? this.favoriteGenre,
        photoUri: clearPhoto ? null : (photoUri ?? this.photoUri),
      );

  Map<String, Object?> toMap() => {
        'uid': uid,
        'email': email,
        'nickname': nickname,
        'description': description,
        'favoriteGenre': favoriteGenre,
        'photoUri': photoUri,
      };

  factory UserEntity.fromMap(Map<String, dynamic> m) => UserEntity(
        uid: (m['uid'] ?? '') as String,
        email: (m['email'] ?? '') as String,
        nickname: (m['nickname'] ?? '') as String,
        description: (m['description'] ?? '') as String,
        favoriteGenre: (m['favoriteGenre'] ?? '') as String,
        photoUri: m['photoUri'] as String?,
      );

  @override
  bool operator ==(Object o) =>
      o is UserEntity &&
      o.uid == uid &&
      o.email == email &&
      o.nickname == nickname &&
      o.description == description &&
      o.favoriteGenre == favoriteGenre &&
      o.photoUri == photoUri;

  @override
  int get hashCode => Object.hash(uid, email, nickname, description, favoriteGenre, photoUri);
}
