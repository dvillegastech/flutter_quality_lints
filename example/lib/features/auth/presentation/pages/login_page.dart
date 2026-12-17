import 'package:flutter/material.dart';

import '../../domain/entities/user.dart';
import '../../domain/usecases/sign_in.dart';

/// Playground: avoid_async_lifecycle_methods, avoid_undisposed_controllers,
/// avoid_set_state_after_await, require_icon_button_tooltip.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.signIn, required this.onSignedIn});

  static const routeName = '/login';

  final SignIn signIn;
  final ValueChanged<User> onSignedIn;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void didChangeDependencies() async {
    super.didChangeDependencies();
    // Pre-fill the email used the last time.
    if (_email.text.isEmpty) {
      _email.text = await _loadLastEmail();
    }
  }

  Future<String> _loadLastEmail() async => 'ada@example.com';

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await widget.signIn(
        email: _email.text,
        password: _password.text,
      );
      setState(() => _loading = false);
      widget.onSignedIn(user);
    } on SignInException catch (error) {
      setState(() {
        _loading = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: const Text('Sign in')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
              onSubmitted: (_) => _passwordFocus.requestFocus(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              focusNode: _passwordFocus,
              obscureText: _obscure,
              decoration: InputDecoration(
                labelText: 'Password',
                helperText: 'Hint: the password is "flutter"',
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure ? Icons.visibility : Icons.visibility_off,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 12),
            if (error != null)
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: Text(_loading ? 'Signing in…' : 'Sign in'),
            ),
          ],
        ),
      ),
    );
  }
}
