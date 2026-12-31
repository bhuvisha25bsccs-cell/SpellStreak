import 'package:flutter/material.dart';

import '../../../app/app_shell.dart';
import '../domain/auth_account.dart';
import '../domain/auth_service.dart';
import 'auth_page.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.authService});

  final AuthService authService;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  AuthAccount? _account;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final account = await widget.authService.restoreSession();
    if (!mounted) return;
    setState(() {
      _account = account;
      _loading = false;
    });
  }

  Future<void> _logout() async {
    await widget.authService.logout();
    if (!mounted) return;
    setState(() => _account = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final account = _account;
    if (account == null) {
      return AuthPage(
        authService: widget.authService,
        onAuth: (account) => setState(() => _account = account),
      );
    }
    return AppShell(account: account, onLogout: _logout);
  }
}
