import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';

class AdminRouteScreen extends StatefulWidget {
  const AdminRouteScreen({
    super.key,
    required this.authService,
    required this.panelBuilder,
    this.protected = false,
  });

  final AuthService authService;
  final Widget Function(BuildContext) panelBuilder;
  final bool protected;

  @override
  State<AdminRouteScreen> createState() => _AdminRouteScreenState();
}

class _AdminRouteScreenState extends State<AdminRouteScreen> {
  User? _checkedUser;
  Future<bool>? _adminCheck;
  int _retry = 0;

  Future<bool> _checkAdmin(User user) {
    if (_checkedUser?.uid != user.uid || _adminCheck == null) {
      _checkedUser = user;
      _adminCheck = widget.authService.isAdmin(user);
    }
    return _adminCheck!;
  }

  void _retryCheck() {
    _adminCheck = null;
    setState(() => _retry++);
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: widget.authService.authStateChanges,
    builder: (context, authSnapshot) {
      if (authSnapshot.hasError) {
        return _AccessMessage(
          message: widget.authService.errorMessage(authSnapshot.error!),
          onRetry: _retryCheck,
        );
      }
      if (authSnapshot.connectionState == ConnectionState.waiting) {
        return const _AccessLoading();
      }

      final user = authSnapshot.data;
      if (user == null) {
        _checkedUser = null;
        _adminCheck = null;
        return widget.protected
            ? const _RedirectHome()
            : AdminLoginScreen(authService: widget.authService);
      }

      return FutureBuilder<bool>(
        key: ValueKey('${user.uid}-$_retry'),
        future: _checkAdmin(user),
        builder: (context, adminSnapshot) {
          if (adminSnapshot.hasError) {
            return _AccessMessage(
              message: widget.authService.errorMessage(adminSnapshot.error!),
              onRetry: _retryCheck,
            );
          }
          if (!adminSnapshot.hasData) return const _AccessLoading();
          if (adminSnapshot.data!) return widget.panelBuilder(context);
          return widget.protected
              ? const _RedirectHome()
              : AdminLoginScreen(
                  authService: widget.authService,
                  initialMessage:
                      'Esta conta ainda não tem permissão de administrador.',
                );
        },
      );
    },
  );
}

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({
    super.key,
    required this.authService,
    this.initialMessage,
  });

  final AuthService authService;
  final String? initialMessage;

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _message;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _message = widget.initialMessage;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _message = null;
    });
    try {
      await widget.authService.signInAdmin(_email.text, _password.text);
    } catch (error) {
      if (mounted) {
        setState(() => _message = widget.authService.errorMessage(error));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Acesso administrativo'),
      leading: IconButton(
        tooltip: 'Voltar para o NexIFPI',
        onPressed: () => Navigator.of(
          context,
        ).pushNamedAndRemoveUntil('/', (route) => false),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
    ),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.admin_panel_settings_outlined,
                      size: 48,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Entrar como administrador',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 20),
                    if (_message != null) ...[
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _message!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _message!.contains('permissão')
                                ? Theme.of(context).colorScheme.error
                                : Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.username],
                      decoration: const InputDecoration(
                        labelText: 'E-mail',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Informe seu e-mail.'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscurePassword,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => _signIn(),
                      decoration: InputDecoration(
                        labelText: 'Senha',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? 'Exibir senha'
                              : 'Ocultar senha',
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Informe sua senha.'
                          : null,
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _loading ? null : _signIn,
                      child: _loading
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Entrar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _AccessLoading extends StatelessWidget {
  const _AccessLoading();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _AccessMessage extends StatelessWidget {
  const _AccessMessage({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onRetry,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _RedirectHome extends StatefulWidget {
  const _RedirectHome();

  @override
  State<_RedirectHome> createState() => _RedirectHomeState();
}

class _RedirectHomeState extends State<_RedirectHome> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      }
    });
  }

  @override
  Widget build(BuildContext context) => const _AccessLoading();
}
