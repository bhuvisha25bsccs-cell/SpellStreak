import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/playful_button.dart';
import '../../../core/widgets/playful_card.dart';
import '../../../core/widgets/playful_icon.dart';
import '../domain/auth_account.dart';
import '../domain/auth_service.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.authService, required this.onAuth});

  final AuthService authService;
  final ValueChanged<AuthAccount> onAuth;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _guardianEmail = TextEditingController();
  final _guardianPassword = TextEditingController();
  AuthRole _role = AuthRole.child;
  bool _register = true;
  bool _busy = false;
  String? _error;

  String? _emailValidator(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email is required.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Enter a valid email.';
    }
    return null;
  }

  String? _passwordValidator(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Password is required.';
    if (password.length < 8) return 'Use at least 8 characters.';
    if (!RegExp(r'[A-Z]').hasMatch(password) ||
        !RegExp(r'[a-z]').hasMatch(password) ||
        !RegExp(r'[0-9]').hasMatch(password)) {
      return 'Use upper, lower, and a number.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final account = _register
          ? await widget.authService.register(
              name: _name.text,
              email: _email.text,
              password: _password.text,
              role: _role,
              guardianEmail: _role == AuthRole.child
                  ? _guardianEmail.text
                  : null,
              guardianPassword: _role == AuthRole.child
                  ? _guardianPassword.text
                  : null,
            )
          : await widget.authService.login(
              email: _email.text,
              password: _password.text,
              role: _role,
            );
      widget.onAuth(account);
    } on AuthException catch (error) {
      setState(() => _error = error.message);
    } on supabase.AuthException catch (error) {
      setState(() => _error = error.message);
    } on supabase.FunctionException catch (error) {
      setState(() => _error = error.toString());
    } on Exception catch (error) {
      setState(
        () => _error =
            'Network or server error. Check your connection and try again. $error',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _guardianEmail.dispose();
    _guardianPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const PlayfulIcon(
                    icon: Icons.auto_stories_rounded,
                    background: AppTheme.royalBlue,
                    foreground: AppTheme.white,
                    size: 64,
                    iconSize: 34,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'SpellStreak',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'A safe spelling adventure for every learner.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('Register')),
                      ButtonSegment(value: false, label: Text('Login')),
                    ],
                    selected: {_register},
                    onSelectionChanged: (selection) =>
                        setState(() => _register = selection.first),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  PlayfulCard(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SegmentedButton<AuthRole>(
                            segments: [
                              for (final role in AuthRole.values)
                                ButtonSegment(
                                  value: role,
                                  label: Text(role.label),
                                ),
                            ],
                            selected: {_role},
                            onSelectionChanged: (selection) =>
                                setState(() => _role = selection.first),
                          ),
                          const SizedBox(height: AppSpacing.xxl),
                          if (_register)
                            TextFormField(
                              controller: _name,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Name',
                              ),
                              validator: (value) =>
                                  (value?.trim().isEmpty ?? true)
                                  ? 'Name is required.'
                                  : null,
                            ),
                          if (_register) const SizedBox(height: AppSpacing.lg),
                          TextFormField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                            ),
                            validator: _emailValidator,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          TextFormField(
                            controller: _password,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Password',
                            ),
                            validator: _register
                                ? _passwordValidator
                                : (value) => value?.isEmpty == true
                                      ? 'Password is required.'
                                      : null,
                          ),
                          if (_register && _role == AuthRole.child) ...[
                            const SizedBox(height: AppSpacing.xxl),
                            Text(
                              'Guardian approval',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'A registered parent/guardian account must approve this child account.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            TextFormField(
                              controller: _guardianEmail,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Guardian email',
                              ),
                              validator: _emailValidator,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            TextFormField(
                              controller: _guardianPassword,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'Guardian password',
                              ),
                              validator: (value) => value?.isEmpty == true
                                  ? 'Guardian password is required.'
                                  : null,
                            ),
                          ],
                          if (_error != null) ...[
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              _error!,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: colors.error),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xxl),
                          PlayfulButton(
                            label: _busy
                                ? 'Please wait...'
                                : (_register ? 'Create account' : 'Login'),
                            icon: _register
                                ? Icons.person_add_rounded
                                : Icons.login_rounded,
                            onPressed: _busy ? () {} : _submit,
                          ),
                        ],
                      ),
                    ),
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
