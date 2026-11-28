import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets.dart';
import '../../demo/demo_data.dart';
import 'session.dart';

/// Pantalla 2: inicio de sesión (usuarios de demo).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _user = TextEditingController();
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _user.dispose();
    _password.dispose();
    super.dispose();
  }

  void _login() =>
      setState(() => _error = ref.read(sessionProvider.notifier).login(_user.text, _password.text));

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 32),
            const Center(child: BrandMark(size: 80)),
            const SizedBox(height: 24),
            Text(demoSchoolName, textAlign: TextAlign.center, style: text.titleMedium),
            Semantics(
              header: true,
              child: Text(
                'Iniciar sesión',
                textAlign: TextAlign.center,
                style: text.headlineMedium,
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _user,
              autocorrect: false,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Usuario',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              obscureText: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _login(),
              decoration: const InputDecoration(
                labelText: 'Contraseña',
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
            ErrorMessage(_error),
            const SizedBox(height: 16),
            FilledButton(onPressed: _login, child: const Text('Conectar')),
            const SizedBox(height: 8),
            Text(
              'Demo: usuario maikol (alumno) o pepe (profesor), contraseña demo.',
              textAlign: TextAlign.center,
              style: text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
