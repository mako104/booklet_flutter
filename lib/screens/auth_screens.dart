import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/auth_view_model.dart';
import '../widgets/common.dart';

final RegExp _emailRe = RegExp(r'^[a-zA-Z0-9\+\.\_\%\-\+]{1,256}\@[a-zA-Z0-9][a-zA-Z0-9\-]{0,64}(\.[a-zA-Z0-9][a-zA-Z0-9\-]{0,25})+$');

class _AuthField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final bool obscure;
  final ValueChanged<String> onChanged;
  const _AuthField({required this.controller, required this.label, this.hint, this.obscure = false, required this.onChanged});

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        onChanged: onChanged,
        obscureText: obscure,
        maxLines: 1,
        decoration: InputDecoration(labelText: label, hintText: hint, border: const OutlineInputBorder()),
      );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final TextEditingController _email;
  late final TextEditingController _password;

  @override
  void initState() {
    super.initState();
    final vm = context.read<AuthViewModel>();
    _email = TextEditingController(text: vm.email);
    _password = TextEditingController(text: vm.password);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _showResetDialog(String initialEmail) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _ResetPasswordDialog(initialEmail: initialEmail),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text('Вход', style: tt.headlineMedium),
                const SizedBox(height: 24),
                _AuthField(controller: _email, label: 'Email', hint: 'example@mail.com', onChanged: vm.onEmailChange),
                const SizedBox(height: 12),
                _AuthField(
                    controller: _password,
                    label: 'Пароль',
                    hint: 'Минимум 6 символов',
                    obscure: true,
                    onChanged: vm.onPasswordChange),
                if (vm.error != null) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(vm.error!, style: tt.bodySmall?.copyWith(color: cs.error)),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: vm.isLoading
                        ? null
                        : () => vm.login(() {
                              Navigator.of(context).pushNamedAndRemoveUntil('/home', (r) => false);
                            }),
                    child: vm.isLoading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: cs.onPrimary),
                          )
                        : const Text('Войти'),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(onPressed: () => Navigator.of(context).pushNamed('/register'), child: const Text('Создать аккаунт')),
                const SizedBox(height: 12),
                TextButton(onPressed: () => _showResetDialog(vm.email), child: const Text('Забыли пароль?')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResetPasswordDialog extends StatefulWidget {
  final String initialEmail;
  const _ResetPasswordDialog({required this.initialEmail});
  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  late final TextEditingController _c = TextEditingController(text: widget.initialEmail);
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _c.text;
    if (email.trim().isEmpty) {
      setState(() => _error = 'Введите email');
      return;
    }
    if (!_emailRe.hasMatch(email)) {
      setState(() => _error = 'Введите корректный email');
      return;
    }
    setState(() => _busy = true);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
      if (!mounted) return;
      Navigator.of(context).pop();
      showToast('Письмо отправлено на $email. Проверьте почту!', long: true);
    } catch (e) {
      final msg = e is FirebaseException ? (e.message ?? '') : e.toString();
      final code = e is FirebaseException ? e.code : '';
      setState(() {
        if (code == 'user-not-found' || msg.contains('no user record')) {
          _error = 'Пользователь с таким email не найден';
        } else if (code == 'network-request-failed' || msg.contains('network')) {
          _error = 'Ошибка сети. Проверьте подключение';
        } else {
          _error = 'Ошибка: $msg';
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Восстановление пароля'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Введите email, на который зарегистрирован аккаунт. Мы отправим письмо со ссылкой для сброса пароля.'),
            const SizedBox(height: 12),
            TextField(
              controller: _c,
              enabled: !_busy,
              maxLines: 1,
              onChanged: (_) => setState(() => _error = null),
              decoration: const InputDecoration(labelText: 'Email', hintText: 'example@mail.com', border: OutlineInputBorder()),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.error)),
            ],
            if (_busy) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : _send, child: const Text('Отправить')),
        TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('Отмена')),
      ],
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  late final TextEditingController _email, _password, _confirm, _nick;

  @override
  void initState() {
    super.initState();
    final vm = context.read<AuthViewModel>();
    _email = TextEditingController(text: vm.email);
    _password = TextEditingController(text: vm.password);
    _confirm = TextEditingController(text: vm.confirmPassword);
    _nick = TextEditingController(text: vm.nickname);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    _nick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Регистрация', style: tt.headlineMedium),
                const SizedBox(height: 24),
                _AuthField(controller: _email, label: 'Email', hint: 'example@mail.com', onChanged: vm.onEmailChange),
                const SizedBox(height: 12),
                _AuthField(
                    controller: _password,
                    label: 'Пароль',
                    hint: 'Минимум 6 символов',
                    obscure: true,
                    onChanged: vm.onPasswordChange),
                const SizedBox(height: 12),
                _AuthField(controller: _confirm, label: 'Повторите пароль', obscure: true, onChanged: vm.onConfirmPasswordChange),
                const SizedBox(height: 12),
                _AuthField(controller: _nick, label: 'Никнейм', hint: 'Как к вам обращаться?', onChanged: vm.onNicknameChange),
                if (vm.error != null) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(vm.error!, style: tt.bodySmall?.copyWith(color: cs.error)),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: vm.isLoading
                        ? null
                        : () => vm.register(() {
                              Navigator.of(context).pushNamedAndRemoveUntil('/home', (r) => false);
                            }),
                    child: vm.isLoading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: cs.onPrimary),
                          )
                        : const Text('Зарегистрироваться'),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: vm.isLoading ? null : () => Navigator.of(context).pushReplacementNamed('/login'),
                  child: const Text('У меня уже есть аккаунт'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
