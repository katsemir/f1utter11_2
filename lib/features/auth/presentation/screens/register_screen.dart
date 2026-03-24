import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../widgets/auth_scaffold.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthController>();

    try {
      await auth.register(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        rememberMe: auth.rememberMe,
      );
      if (mounted) context.go('/profile');
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthController>(
      builder: (context, auth, _) {
        return AuthScaffold(
          title: 'Реєстрація',
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: _validateEmail,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(labelText: 'Пароль'),
                  obscureText: true,
                  validator: _validatePassword,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirmPasswordController,
                  decoration: const InputDecoration(labelText: 'Підтвердіть пароль'),
                  obscureText: true,
                  validator: _validateConfirmPassword,
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  value: auth.rememberMe,
                  onChanged: (value) => auth.setRememberMe(value ?? false),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Зберегти сесію'),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                if (auth.errorMessage != null)
                  Text(
                    auth.errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: auth.isLoading ? null : _submit,
                  child: auth.isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Створити акаунт'),
                ),
                TextButton(
                  onPressed: () => context.go('/login'),
                  child: const Text('Вже є акаунт? Увійти'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Введіть email';
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(email)) return 'Некоректний email';
    return null;
  }

  String? _validatePassword(String? value) {
    if ((value ?? '').trim().length < 8) {
      return 'Пароль має містити мінімум 8 символів';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value?.trim() != _passwordController.text.trim()) {
      return 'Паролі не співпадають';
    }
    return _validatePassword(value);
  }
}
