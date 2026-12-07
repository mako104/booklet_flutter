import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../data/book_repository.dart';
import '../data/models.dart';
import '../data/user_repositories.dart';

class ProfileViewModel extends ChangeNotifier {
  final UserRepositoryFirebase firestoreRepository;
  final UserRepository userRepository;
  final FirebaseAuth auth;
  final BookRepository _bookRepo = BookRepository();
  late final String uid;
  StreamSubscription<UserEntity?>? _sub;
  bool _disposed = false;

  UserEntity? _firestoreUser;
  String? _localPhotoPath;
  int favoriteCount = 0;
  File? profileImage;

  ProfileViewModel({required this.firestoreRepository, required this.userRepository, required this.auth}) {
    uid = auth.currentUser!.uid;
    _sub = firestoreRepository.getUser(uid).listen((u) {
      _firestoreUser = u;
      _notify();
    });
    loadLocalData();
  }

  UserEntity? get user {
    final f = _firestoreUser;
    if (f == null) return null;
    return f.copyWith(photoUri: _localPhotoPath, clearPhoto: _localPhotoPath == null);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }

  Future<void> loadLocalData() async {
    final local = await userRepository.getUser(uid);
    final localPath = local?.photoUri;
    _localPhotoPath = localPath;
    if (localPath != null) {
      final file = File(localPath);
      if (await file.exists()) {
        profileImage = file;
      } else {
        profileImage = null;
        await userRepository.updateUser(local!.copyWith(clearPhoto: true));
      }
    } else {
      profileImage = null;
    }
    try {
      favoriteCount = await _bookRepo.getFavoritesCount();
    } catch (_) {
      favoriteCount = 0;
    }
    _notify();
  }

  Future<void> updateProfile(String nickname, String description, String favoriteGenre) async {
    final current = user;
    if (current == null) return;
    final updated = current.copyWith(nickname: nickname, description: description, favoriteGenre: favoriteGenre, clearPhoto: true);
    await firestoreRepository.updateUser(updated);
  }

  Future<void> updateProfilePicture(String sourcePath) async {
    try {
      final savedPath = await userRepository.saveProfileImage(uid, sourcePath);
      final currentLocal = await userRepository.getUser(uid);
      if (currentLocal != null) {
        await userRepository.updateUser(currentLocal.copyWith(photoUri: savedPath));
      } else {
        final fu = user;
        if (fu != null) {
          await userRepository.insertUser(UserEntity(
            uid: uid,
            email: fu.email,
            nickname: fu.nickname,
            description: fu.description,
            favoriteGenre: fu.favoriteGenre,
            photoUri: savedPath,
          ));
        }
      }
      // сбрасываем кэш изображения с тем же путём
      await FileImage(File(savedPath)).evict();
      _localPhotoPath = savedPath;
      profileImage = File(savedPath);
      _notify();
    } catch (e) {
      debugPrint('updateProfilePicture: $e');
    }
  }

  Future<void> removeUserPhoto() async {
    try {
      await userRepository.deleteProfileImage(uid);
      final local = await userRepository.getUser(uid);
      if (local != null) await userRepository.updateUser(local.copyWith(clearPhoto: true));
      _localPhotoPath = null;
      profileImage = null;
      _notify();
    } catch (e) {
      debugPrint('removeUserPhoto: $e');
    }
  }

  /// Возвращает null при успехе или текст ошибки.
  Future<String?> deleteAccount(String password) async {
    final fu = auth.currentUser;
    if (fu == null) return 'Пользователь не авторизован';
    try {
      final email = fu.email;
      if (email == null) return 'Email не доступен';
      await fu.reauthenticateWithCredential(EmailAuthProvider.credential(email: email, password: password));
      await firestoreRepository.deleteUser(uid);
      await userRepository.deleteUserAndImage(uid);
      await fu.delete();
      return null;
    } catch (e) {
      if (e is FirebaseException && e.message != null) return e.message;
      return 'Ошибка удаления. Проверьте пароль';
    }
  }

  Future<void> logout() async {
    await auth.signOut();
    _localPhotoPath = null;
    profileImage = null;
    favoriteCount = 0;
    _notify();
  }
}
