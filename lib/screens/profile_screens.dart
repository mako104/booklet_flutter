import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/user_repositories.dart';
import '../viewmodels/profile_view_model.dart';
import '../viewmodels/theme_view_model.dart';
import '../widgets/common.dart';

Widget _avatar(ProfileViewModel vm) {
  final f = vm.profileImage;
  return ClipOval(
    child: SizedBox(
      width: 120,
      height: 120,
      child: f != null
          ? Image.file(f, key: ValueKey(f.path + f.lastModifiedSync().toString()), fit: BoxFit.cover)
          : Image.asset('assets/images/reader.png', fit: BoxFit.cover),
    ),
  );
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProfileViewModel>().loadLocalData();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    final theme = context.watch<ThemeViewModel>();
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final user = vm.user;
    final genre = (user?.favoriteGenre.trim().isNotEmpty ?? false) ? user!.favoriteGenre : 'Не указан';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Профиль'),
        actions: [
          IconButton(
            tooltip: 'Сменить тему',
            onPressed: () => theme.toggleTheme(!theme.isDarkTheme),
            icon: Icon(theme.isDarkTheme ? Icons.wb_sunny : Icons.dark_mode),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              _avatar(vm),
              const SizedBox(height: 12),
              Text(user?.nickname ?? 'Гость', style: tt.headlineSmall),
              Text(user?.description ?? 'Описание отсутствует', style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: AppCard(
                  elevation: 3,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Email: ${user?.email ?? 'Не указан'}'),
                        const SizedBox(height: 8),
                        Text('Любимый жанр: $genre'),
                        const SizedBox(height: 8),
                        Text('Избранные книги: ${vm.favoriteCount}'),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FractionallySizedBox(
                widthFactor: 0.7,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pushNamed('/edit_profile').then((_) {
                    if (mounted) vm.loadLocalData();
                  }),
                  child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.edit, size: 18),
                    SizedBox(width: 8),
                    Flexible(child: Text('Редактировать профиль', overflow: TextOverflow.ellipsis)),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              FractionallySizedBox(
                widthFactor: 0.7,
                child: OutlinedButton(
                  onPressed: () async {
                    final nav = Navigator.of(context);
                    await vm.logout();
                    nav.pushNamedAndRemoveUntil('/login', (r) => false);
                  },
                  child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.exit_to_app, size: 18),
                    SizedBox(width: 8),
                    Flexible(child: Text('Выйти из аккаунта', overflow: TextOverflow.ellipsis)),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Маршрут /edit_profile создаёт собственный ProfileViewModel (как в Kotlin).
class EditProfileRoute extends StatelessWidget {
  const EditProfileRoute({super.key});
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (_) => ProfileViewModel(
          firestoreRepository: UserRepositoryFirebase(),
          userRepository: UserRepository(),
          auth: FirebaseAuth.instance,
        ),
        child: const EditProfileScreen(),
      );
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nick = TextEditingController();
  final _desc = TextEditingController();
  final _genre = TextEditingController();
  final _email = TextEditingController();
  late final ProfileViewModel _vm;
  dynamic _lastUser;

  @override
  void initState() {
    super.initState();
    _vm = context.read<ProfileViewModel>();
    _vm.addListener(_syncFields);
    _syncFields();
  }

  void _syncFields() {
    final u = _vm.user;
    if (u != null && u != _lastUser) {
      _lastUser = u;
      _nick.text = u.nickname;
      _desc.text = u.description;
      _genre.text = u.favoriteGenre;
    }
    _email.text = u?.email ?? '';
  }

  @override
  void dispose() {
    _vm.removeListener(_syncFields);
    _nick.dispose();
    _desc.dispose();
    _genre.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.image);
    final p = r?.files.single.path;
    if (p != null) await _vm.updateProfilePicture(p);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Редактировать профиль'),
        leading: IconButton(
          tooltip: 'Назад',
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            GestureDetector(onTap: _pickImage, child: _avatar(vm)),
            const SizedBox(height: 12),
            if (vm.profileImage != null)
              TextButton(
                onPressed: () {
                  vm.removeUserPhoto();
                  showToast('Фото удалено');
                },
                child: Text('Удалить фото', style: TextStyle(color: cs.error)),
              ),
            const SizedBox(height: 24),
            TextField(
              controller: _email,
              enabled: false,
              style: TextStyle(color: cs.onSurface),
              decoration: InputDecoration(
                labelText: 'Email',
                border: const OutlineInputBorder(),
                disabledBorder: OutlineInputBorder(borderSide: BorderSide(color: cs.outline)),
                labelStyle: TextStyle(color: cs.onSurfaceVariant),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nick,
              maxLines: 1,
              decoration: const InputDecoration(labelText: 'Никнейм', hintText: 'Введите никнейм', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _desc,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(labelText: 'Описание', hintText: 'Расскажите о себе', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _genre,
              maxLines: 1,
              decoration: const InputDecoration(
                  labelText: 'Любимый жанр', hintText: 'Например: Фантастика', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 24),
            FractionallySizedBox(
              widthFactor: 0.7,
              child: FilledButton(
                onPressed: () async {
                  final nav = Navigator.of(context);
                  await vm.updateProfile(_nick.text.trim(), _desc.text.trim(), _genre.text.trim());
                  showToast('Профиль сохранён');
                  nav.pop();
                },
                child: const Text('Сохранить'),
              ),
            ),
            const SizedBox(height: 24),
            FractionallySizedBox(
              widthFactor: 0.7,
              child: OutlinedButton(
                onPressed: () => showDialog<void>(context: context, builder: (_) => const _ChangePasswordDialog()),
                child: const Text('Изменить пароль'),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => _DeleteAccountDialog(vm: vm),
              ),
              child: Text('Удалить аккаунт', style: TextStyle(color: cs.error)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();
  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _cur = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _cur.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_cur.text.trim().isEmpty) {
      setState(() => _error = 'Введите текущий пароль');
    } else if (_new.text.length < 6) {
      setState(() => _error = 'Новый пароль должен содержать минимум 6 символов');
    } else if (_new.text != _confirm.text) {
      setState(() => _error = 'Пароли не совпадают');
    } else {
      try {
        final u = FirebaseAuth.instance.currentUser;
        final email = u?.email;
        if (u == null || email == null) {
          setState(() => _error = 'Пользователь не авторизован');
          return;
        }
        await u.reauthenticateWithCredential(EmailAuthProvider.credential(email: email, password: _cur.text));
        await u.updatePassword(_new.text);
        if (!mounted) return;
        Navigator.of(context).pop();
        showToast('Пароль успешно изменён');
      } catch (e) {
        final code = e is FirebaseException ? e.code : '';
        final msg = e is FirebaseException ? (e.message ?? '') : e.toString();
        setState(() {
          if (code == 'wrong-password' || code == 'invalid-credential' || msg.contains('password is invalid')) {
            _error = 'Неверный текущий пароль';
          } else if (code == 'network-request-failed' || msg.contains('network')) {
            _error = 'Ошибка сети. Проверьте подключение';
          } else {
            _error = 'Ошибка: $msg';
          }
        });
      }
    }
  }

  Widget _f(TextEditingController c, String label, [String? hint]) => TextField(
        controller: c,
        obscureText: true,
        maxLines: 1,
        decoration: InputDecoration(labelText: label, hintText: hint, border: const OutlineInputBorder()),
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Изменить пароль'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _f(_cur, 'Текущий пароль', 'Введите текущий пароль'),
            const SizedBox(height: 12),
            _f(_new, 'Новый пароль', 'Минимум 6 символов'),
            const SizedBox(height: 12),
            _f(_confirm, 'Повторите новый пароль'),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(_error!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.error)),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _submit, child: const Text('Изменить')),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Отмена')),
      ],
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  final ProfileViewModel vm;
  const _DeleteAccountDialog({required this.vm});
  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _pass = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pass.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_pass.text.trim().isEmpty) {
      setState(() => _error = 'Введите пароль');
      return;
    }
    final nav = Navigator.of(context, rootNavigator: true);
    final err = await widget.vm.deleteAccount(_pass.text);
    if (err == null) {
      showToast('Аккаунт удалён');
      nav.pushNamedAndRemoveUntil('/login', (r) => false);
    } else if (mounted) {
      setState(() => _error = err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Удалить аккаунт'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Это действие нельзя отменить. Введите пароль для подтверждения:'),
            const SizedBox(height: 12),
            TextField(
              controller: _pass,
              obscureText: true,
              maxLines: 1,
              decoration: const InputDecoration(labelText: 'Пароль', hintText: 'Введите пароль', border: OutlineInputBorder()),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _delete, child: const Text('Удалить', style: TextStyle(color: Colors.red))),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Отмена')),
      ],
    );
  }
}
