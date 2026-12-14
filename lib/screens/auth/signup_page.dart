import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import 'login_page.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _schoolCode = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _schoolCode.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthService>();
    final userId = await auth.signUp(
      email: _email.text.trim(),
      password: _password.text,
      fullName: _name.text.trim(),
      schoolCode: _schoolCode.text.trim(),
    );
    if (!mounted) return;
    if (userId != null) {
      Navigator.pushNamedAndRemoveUntil(context, '/pin-setup', (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
        title: 'Create a school account',
        subtitle:
            'Start setting up your Ashthvinayak International School workspace.',
        child: Consumer<AuthService>(
          builder: (context, auth, _) => Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _field(_name, 'Your full name'),
                const SizedBox(height: 14),
                _field(_email, 'Email address', email: true),
                const SizedBox(height: 14),
                _field(_schoolCode, 'School code'),
                const SizedBox(height: 14),
                _field(_password, 'Password', secret: true),
                if (auth.error != null) ...[
                  const SizedBox(height: 12),
                  Text(auth.error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: auth.isLoading ? null : _submit,
                  child: auth.isLoading
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Create account'),
                ),
                TextButton(
                  onPressed: () =>
                      Navigator.pushReplacementNamed(context, '/login'),
                  child: const Text('I already have an account'),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _field(TextEditingController controller, String label,
      {bool email = false, bool secret = false}) {
    return TextFormField(
      controller: controller,
      keyboardType: email ? TextInputType.emailAddress : TextInputType.text,
      obscureText: secret,
      decoration: InputDecoration(labelText: label),
      validator: (value) {
        if (value == null || value.trim().isEmpty) return 'Required';
        if (email && !value.contains('@')) return 'Enter a valid email address';
        if (secret && value.length < 8) return 'Use at least 8 characters';
        return null;
      },
    );
  }
}
