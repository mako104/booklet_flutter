import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../data/models.dart';
import '../data/user_repositories.dart';

class AuthViewModel extends ChangeNotifier {
  final FirebaseAuth auth;
  final UserRepositoryFirebase firestoreRepository;
  final UserRepository localRepository;

  AuthViewModel({required this.auth, required this.firestoreRepository, required this.localRepository});

  String email = '';
  String password = '';
  String confirmPassword = '';
  String nickname = '';
  bool isLoading = false;
  String? error;
  bool isSuccess = false;

  void onEmailChange(String v) {
    email = v;
    notifyListeners();
  }

  void onPasswordChange(String v) {
    password = v;
    notifyListeners();
  }

  void onConfirmPasswordChange(String v) {
    confirmPassword = v;
    notifyListeners();
  }

  void onNicknameChange(String v) {
    nickname = v;
    notifyListeners();
  }

  Future<void> login(VoidCallback onSuccess) async {
    if (email.trim().isEmpty || password.trim().isEmpty) {
      error = 'Введите email и пароль';
      notifyListeners();
      return;
    }
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      final uid = auth.currentUser?.uid;
      if (uid == null) throw Exception('UID не получен');

      final existingLocalUser = await localRepository.getUser(uid);
      if (existingLocalUser == null) {
        final fsUser = await firestoreRepository.getUserOnce(uid);
        if (fsUser != null) {
          final photoFile = await localRepository.getProfileImageFile(uid);
          await localRepository.insertUser(UserEntity(
            uid: uid,
            email: fsUser.email,
            nickname: fsUser.nickname,
            description: fsUser.description,
            favoriteGenre: fsUser.favoriteGenre,
            photoUri: photoFile?.path,
          ));
        }
      }
      isLoading = false;
      isSuccess = true;
      notifyListeners();
      onSuccess();
    } catch (e) {
      isLoading = false;
      error = _message(e);
      notifyListeners();
    }
  }

  Future<void> register(VoidCallback onSuccess) async {
    if (email.trim().isEmpty || password.trim().isEmpty || confirmPassword.trim().isEmpty || nickname.trim().isEmpty) {
      error = 'Заполните все поля';
      notifyListeners();
      return;
    }
    if (password != confirmPassword) {
      error = 'Пароли не совпадают';
      notifyListeners();
      return;
    }
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final result = await auth.createUserWithEmailAndPassword(email: email, password: password);
      final uid = result.user?.uid;
      if (uid == null) throw Exception('UID не получен');
      final user = UserEntity(uid: uid, email: email, nickname: nickname);
      await firestoreRepository.createUser(user);
      await localRepository.insertUser(user);
      isLoading = false;
      isSuccess = true;
      notifyListeners();
      onSuccess();
    } catch (e) {
      isLoading = false;
      error = _message(e) ?? 'Ошибка регистрации';
      notifyListeners();
    }
  }

  void resetState() {
    email = '';
    password = '';
    confirmPassword = '';
    nickname = '';
    isLoading = false;
    error = null;
    isSuccess = false;
    notifyListeners();
  }

  String? _message(Object e) {
    if (e is FirebaseException) return e.message;
    if (e is Exception) return e.toString().replaceFirst('Exception: ', '');
    return e.toString();
  }
}
