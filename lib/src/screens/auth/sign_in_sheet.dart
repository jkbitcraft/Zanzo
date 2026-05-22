// Bottom sheet: log in, register, forgot password, and show errors.

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../features/auth/data/auth_service.dart';
import '../../shared/errors/user_facing_error.dart';

class SignInSheet extends StatefulWidget {
  const SignInSheet({super.key, AuthService? authService})
      : _authService = authService;

  /// For tests only; normally uses real Firebase auth.
  final AuthService? _authService;

  @override
  State<SignInSheet> createState() => _SignInSheetState();
}

class _SignInSheetState extends State<SignInSheet> {
  late final AuthService _auth =
      widget._authService ?? AuthService(FirebaseAuth.instance);

  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _isLogin = true;
  bool _busy = false;
  bool _obscurePassword = true;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _showForgotPasswordDialog() async {
    final messenger = ScaffoldMessenger.of(context);
    final emailController = TextEditingController(text: _email.text.trim());
    final sent = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        var sending = false;
        String? dialogError;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> sendReset() async {
              final email = emailController.text.trim();
              if (email.isEmpty) {
                setDialogState(
                  () => dialogError = 'Enter the email for your account.',
                );
                return;
              }
              setDialogState(() {
                sending = true;
                dialogError = null;
              });
              try {
                await _auth.sendPasswordResetEmail(email: email);
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext, true);
                }
              } catch (e) {
                setDialogState(() {
                  dialogError = userFacingErrorMessage(e);
                  sending = false;
                });
              }
            }

            return AlertDialog(
              title: const Text('Reset password'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'We will email you a link to choose a new password.',
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(labelText: 'Email'),
                    enabled: !sending,
                  ),
                  if (dialogError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      dialogError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: sending
                      ? null
                      : () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: sending ? null : sendReset,
                  child: Text(sending ? 'Sending…' : 'Send link'),
                ),
              ],
            );
          },
        );
      },
    );
    emailController.dispose();
    if (!mounted || sent != true) return;
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'If that email is registered, a reset link is on its way.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isLogin ? 'Sign in to post' : 'Create account',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: 'Email'),
                enabled: !_busy,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                obscureText: _obscurePassword,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: IconButton(
                    onPressed: _busy
                        ? null
                        : () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                    tooltip: _obscurePassword
                        ? 'Show password'
                        : 'Hide password',
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                enabled: !_busy,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (_info != null) ...[
                const SizedBox(height: 12),
                Text(
                  _info!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy
                    ? null
                    : () async {
                        final email = _email.text.trim();
                        final pass = _password.text;
                        if (email.isEmpty || pass.isEmpty) {
                          setState(() {
                            _error = 'Email and password required.';
                            _info = null;
                          });
                          return;
                        }
                        setState(() {
                          _busy = true;
                          _error = null;
                          _info = null;
                        });
                        try {
                          if (_isLogin) {
                            await _auth.signInWithEmail(
                              email: email,
                              password: pass,
                            );
                            await _auth.reloadCurrentUser();
                            if (!_auth.isCurrentUserEmailVerified) {
                              setState(() {
                                _info =
                                    'Signed in. Check your inbox to verify your email, or resend from Settings.';
                              });
                              await Future<void>.delayed(
                                const Duration(milliseconds: 2200),
                              );
                            }
                          } else {
                            await _auth.registerWithEmail(
                              email: email,
                              password: pass,
                            );
                            await _auth.sendEmailVerification();
                            setState(() {
                              _info =
                                  'Account created. Check your inbox for a verification link.';
                            });
                            await Future<void>.delayed(
                              const Duration(milliseconds: 2200),
                            );
                          }
                          if (!context.mounted) return;
                          Navigator.of(context).pop(true);
                        } catch (e) {
                          setState(() => _error = userFacingErrorMessage(e));
                        } finally {
                          if (mounted) setState(() => _busy = false);
                        }
                      },
                child: Text(_isLogin ? 'Sign in' : 'Create account'),
              ),
              if (_isLogin) ...[
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _busy ? null : _showForgotPasswordDialog,
                    child: const Text('Forgot password?'),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _isLogin = !_isLogin;
                          _error = null;
                          _info = null;
                        }),
                child: Text(
                  _isLogin
                      ? 'Need an account? Create one'
                      : 'Already have an account? Sign in',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Browsing is anonymous. Signing in is only required to post.',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

