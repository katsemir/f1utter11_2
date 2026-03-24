import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = context.read<AuthController>().user;
    if (user != null && _nameController.text.isEmpty) {
      _nameController.text = user.name;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthController>(
      builder: (context, auth, _) {
        final user = auth.user;
        if (user == null) {
          return const Scaffold(body: Center(child: Text('Користувача не знайдено')));
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Профіль'),
            actions: [
              IconButton(
                onPressed: () async {
                  await auth.fetchProfile();
                  if (mounted && auth.user != null) {
                    _nameController.text = auth.user!.name;
                  }
                },
                icon: const Icon(Icons.refresh),
              ),
              IconButton(
                onPressed: () async {
                  await auth.logout();
                  if (context.mounted) context.go('/login');
                },
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: ListView(
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ID: ${user.id}'),
                        const SizedBox(height: 8),
                        Text('Email: ${user.email}'),
                        const SizedBox(height: 8),
                        Text('Name: ${user.name}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Імʼя',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: auth.isLoading
                      ? null
                      : () async {
                          try {
                            await auth.updateProfile(name: _nameController.text.trim());
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Профіль оновлено')),
                              );
                            }
                          } catch (_) {}
                        },
                  child: const Text('Оновити профіль'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => context.go('/change-password'),
                  child: const Text('Змінити пароль'),
                ),
                const SizedBox(height: 12),
                FutureBuilder<bool>(
                  future: auth.canCheckBiometrics(),
                  builder: (context, snapshot) {
                    final supported = snapshot.data ?? false;
                    if (!supported) return const SizedBox.shrink();
                    return SwitchListTile(
                      title: const Text('Біометричне розблокування'),
                      value: auth.biometricsEnabled,
                      onChanged: auth.setBiometricEnabled,
                    );
                  },
                ),
                if (auth.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      auth.errorMessage!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
