import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_failure.dart';
import '../../../../core/validators/auth_validators.dart';
import '../../../../core/validators/book_validators.dart';
import '../providers/auth_providers.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  bool _register = false;
  bool _forgotPassword = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void initState() {
    super.initState();
    for (final controller in [
      _nameController,
      _emailController,
      _passwordController,
      _confirmController,
    ]) {
      controller.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _nameController,
      _emailController,
      _passwordController,
      _confirmController,
    ]) {
      controller
        ..removeListener(_refresh)
        ..dispose();
    }
    super.dispose();
  }

  void _refresh() => setState(() {});

  bool get _canSubmit {
    final emailValid = AuthValidators.email(_emailController.text).isValid;
    if (_forgotPassword) return emailValid;
    if (!_register) return emailValid && _passwordController.text.isNotEmpty;
    return emailValid &&
        AuthValidators.name(_nameController.text).isValid &&
        AuthValidators.password(_passwordController.text).isValid &&
        AuthValidators.confirmPassword(
          _passwordController.text,
          _confirmController.text,
        ).isValid;
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    final controller = ref.read(authControllerProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);

    if (_forgotPassword) {
      await controller.sendPasswordReset(_emailController.text);
      final state = ref.read(authControllerProvider);
      if (!mounted) return;
      final error = state.error;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            error is AppFailure
                ? error.message
                : 'Password reset email sent.',
          ),
        ),
      );
      return;
    }

    if (_register) {
      await controller.signUp(
        email: _emailController.text,
        password: _passwordController.text,
        fullName: _nameController.text,
      );
    } else {
      await controller.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
    }

    final state = ref.read(authControllerProvider);
    if (state.hasError && mounted) {
      final error = state.error;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            error is AppFailure
                ? error.message
                : _register
                    ? AppFailure.signup.message
                    : AppFailure.login.message,
          ),
        ),
      );
      return;
    }

    if (_register && mounted) {
      final email = AuthValidators.normalizeEmail(_emailController.text);
      setState(() {
        _register = false;
        _forgotPassword = false;
        _passwordController.clear();
        _confirmController.clear();
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Account created. Check your email inbox for the verification link, then sign in with $email.',
          ),
          duration: const Duration(seconds: 6),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final loading = authState.isLoading;
    final emailValidation = AuthValidators.email(_emailController.text);
    final nameValidation = AuthValidators.name(_nameController.text);
    final confirmValidation = AuthValidators.confirmPassword(
      _passwordController.text,
      _confirmController.text,
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.menu_book_rounded,
                    size: 56,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _forgotPassword
                        ? 'Reset Password'
                        : _register
                            ? 'Create Account'
                            : 'Welcome Back',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Your personal book library, anywhere.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 28),
                  if (_register && !_forgotPassword) ...[
                    TextField(
                      controller: _nameController,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.person_outline_rounded),
                        labelText: 'Full name',
                        errorText:
                            _nameController.text.isEmpty ? null : nameValidation.error,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _emailController,
                    textInputAction: TextInputAction.next,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.email_outlined),
                      labelText: 'Email',
                      helperText: AuthValidators.normalizeEmail(_emailController.text),
                      errorText:
                          _emailController.text.isEmpty ? null : emailValidation.error,
                    ),
                  ),
                  if (!_forgotPassword) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction:
                          _register ? TextInputAction.next : TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        labelText: 'Password',
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? 'Show password'
                              : 'Hide password',
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          icon: Icon(_obscurePassword
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded),
                        ),
                      ),
                      onSubmitted: (_) => _register ? null : _submit(),
                    ),
                    if (_register) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Use a strong password to protect your account. It should be at least 8 characters long and include uppercase, lowercase, a number, and a symbol.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _confirmController,
                        obscureText: _obscureConfirm,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          prefixIcon:
                              const Icon(Icons.verified_user_outlined),
                          labelText: 'Confirm password',
                          errorText: _confirmController.text.isEmpty
                              ? null
                              : confirmValidation.error,
                          suffixIcon: IconButton(
                            tooltip: _obscureConfirm
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: () => setState(
                              () => _obscureConfirm = !_obscureConfirm,
                            ),
                            icon: Icon(_obscureConfirm
                                ? Icons.visibility_rounded
                                : Icons.visibility_off_rounded),
                          ),
                        ),
                        onSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: 6),
                      _ValidationLine(result: confirmValidation),
                    ],
                  ],
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _canSubmit && !loading ? _submit : null,
                    icon: loading
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(_forgotPassword
                            ? Icons.mail_outline_rounded
                            : _register
                                ? Icons.person_add_alt_rounded
                                : Icons.login_rounded),
                    label: Text(
                      _forgotPassword
                          ? 'Send Reset Email'
                          : _register
                              ? 'Sign Up'
                              : 'Sign In',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: loading
                        ? null
                        : () => setState(() {
                              _forgotPassword = false;
                              _register = !_register;
                            }),
                    child: Text(_register
                        ? 'Already have an account? Sign in'
                        : 'New here? Create an account'),
                  ),
                  TextButton(
                    onPressed: loading
                        ? null
                        : () => setState(() {
                              _forgotPassword = !_forgotPassword;
                              if (_forgotPassword) _register = false;
                            }),
                    child: Text(
                      _forgotPassword ? 'Back to sign in' : 'Forgot password?',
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


class _ValidationLine extends StatelessWidget {
  const _ValidationLine({required this.result});

  final ValidationResult result;

  @override
  Widget build(BuildContext context) {
    final color = result.isValid
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.error;
    return Row(
      children: [
        Icon(
          result.isValid ? Icons.check_circle_outline : Icons.cancel_outlined,
          size: 18,
          color: color,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(result.message ?? result.error ?? '',
              style: TextStyle(color: color)),
        ),
      ],
    );
  }
}
