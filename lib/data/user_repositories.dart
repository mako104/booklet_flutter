import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;

import 'app_database.dart';
import 'models.dart';

/// Локальный репозиторий (Room UserDao + UserRepository).
class UserRepository {
  Future<UserEntity?> getUser(String uid) async {
    final db = await AppDatabase.instance;
    final rows = await db.query('users', where: 'uid = ?', whereArgs: [uid], limit: 1);
    return rows.isEmpty ? null : UserEntity.fromMap(rows.first);
  }

  Future<void> insertUser(UserEntity u) async {
    final db = await AppDatabase.instance;
    await db.insert('users', u.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateUser(UserEntity u) async {
    final db = await AppDatabase.instance;
    await db.update('users', u.toMap(), where: 'uid = ?', whereArgs: [u.uid]);
  }

  Future<void> deleteUser(String uid) async {
    final db = await AppDatabase.instance;
    await db.delete('users', where: 'uid = ?', whereArgs: [uid]);
  }

  Future<File> _photoFile(String uid) async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/profile_photo_$uid.jpg');
  }

  Future<String> saveProfileImage(String uid, String sourcePath) async {
    final out = await _photoFile(uid);
    await File(sourcePath).copy(out.path);
    return out.path;
  }

  Future<bool> deleteProfileImage(String uid) async {
    final f = await _photoFile(uid);
    if (await f.exists()) {
      await f.delete();
    }
    return true;
  }

  Future<void> deleteUserAndImage(String uid) async {
    await deleteProfileImage(uid);
    await deleteUser(uid);
  }

  Future<File?> getProfileImageFile(String uid) async {
    final f = await _photoFile(uid);
    return await f.exists() ? f : null;
  }
}

/// UserRepositoryFirebase (Firestore, коллекция "users")
class UserRepositoryFirebase {
  final CollectionReference<Map<String, dynamic>> _users = FirebaseFirestore.instance.collection('users');

  Stream<UserEntity?> getUser(String uid) async* {
    try {
      await for (final snap in _users.doc(uid).snapshots()) {
        final data = snap.data();
        yield data == null ? null : UserEntity.fromMap(data);
      }
    } catch (_) {
      yield null;
    }
  }

  Future<UserEntity?> getUserOnce(String uid) async {
    final snap = await _users.doc(uid).get();
    final data = snap.data();
    return data == null ? null : UserEntity.fromMap(data);
  }

  Future<void> updateUser(UserEntity user) => _users.doc(user.uid).set(user.toMap());
  Future<void> createUser(UserEntity user) => _users.doc(user.uid).set(user.toMap());
  Future<void> deleteUser(String uid) => _users.doc(uid).delete();
}
