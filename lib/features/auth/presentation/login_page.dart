import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_error_handler.dart';
import '../../../core/network/api_client.dart';
import 'auth_viewmodel.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final form = GlobalKey<FormState>();
  final username = TextEditingController(), password = TextEditingController();
  @override
  void dispose() {
    username.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authViewModelProvider);
    final expired = ref.watch(sessionExpiredProvider) > 0;
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: form,
              child: Column(
                children: [
                  const Icon(Icons.inventory_2_outlined, size: 64),
                  Text(
                    'StockLite',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: username,
                    decoration: const InputDecoration(labelText: 'Usuário'),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Campo obrigatório.'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: password,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Senha'),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Campo obrigatório.' : null,
                  ),
                  const SizedBox(height: 16),
                  if (expired)
                    const Text(
                      'Sua sessão expirou. Entre novamente para continuar.',
                    ),
                  if (session.hasError)
                    Text(
                      readableError(session.error!),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  if (session.isLoading)
                    const CircularProgressIndicator()
                  else
                    FilledButton(
                      onPressed: () {
                        if (form.currentState!.validate()) {
                          ref
                              .read(authViewModelProvider.notifier)
                              .login(username.text.trim(), password.text);
                        }
                      },
                      child: const Text('Entrar'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
