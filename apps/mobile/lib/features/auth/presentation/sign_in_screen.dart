import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../application/auth_providers.dart';
import '../data/auth_repository.dart';

/// Screen ID: `AUTH-MOB-008` — Sign in to your Account (`screen_02.png`).
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _friendlyError(Object err) {
    if (err is FirebaseAuthException) {
      if (err.code == 'unauthorized-domain') {
        return 'Domain not authorized in Firebase. Use http://localhost:8080 or add 127.0.0.1 in Firebase Console → Authentication → Settings → Authorized domains.';
      }
      if (err.code == 'operation-not-allowed') {
        return 'This sign-in provider is not enabled yet in Firebase Console (sprintx-dev → Authentication → Sign-in method).';
      }
      return err.message ?? 'Authentication failed (${err.code}).';
    }
    if (err is DioException) {
      final data = err.response?.data;
      if (data is Map && data['detail'] is String) {
        return data['detail'] as String;
      }
      return 'Unable to reach SprintX API. Check that the backend server is running.';
    }
    return err.toString().replaceFirst('Bad state: ', '');
  }

  Future<void> _openMobileOtpSheet() async {
    final repo = ref.read(authRepositoryProvider);
    if (!repo.isReady) {
      _showMessage(
        'Firebase not active on this platform yet (on Web pass --dart-define=FIREBASE_WEB_APP_ID=<id>).',
      );
      return;
    }

    final session = await Navigator.of(context).push<AuthUserSession>(
      MaterialPageRoute<AuthUserSession>(
        fullscreenDialog: true,
        builder: (_) => _MobileOtpSheet(
          repo: repo,
          friendlyError: _friendlyError,
        ),
      ),
    );
    if (!mounted || session == null) return;
    context.go(session.onboardingCompleted ? '/home' : '/onboarding/persona');
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    ref.read(onboardingDraftProvider.notifier).updateEmail(_emailController.text);
    final repo = ref.read(authRepositoryProvider);
    if (!repo.isReady) {
      _showMessage(
        'Firebase not active on this platform yet (on Web pass --dart-define=FIREBASE_WEB_APP_ID=<id>).',
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final session = await repo.signInWithEmail(
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      context.go(session.onboardingCompleted ? '/home' : '/onboarding/persona');
    } catch (err) {
      _showMessage(_friendlyError(err));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    final repo = ref.read(authRepositoryProvider);
    if (!repo.isReady) {
      _showMessage(
        'Firebase not active on this platform yet (on Web pass --dart-define=FIREBASE_WEB_APP_ID=<id>).',
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final session = await repo.signInWithGoogle();
      if (!mounted) return;
      context.go(session.onboardingCompleted ? '/home' : '/onboarding/persona');
    } catch (err) {
      _showMessage(_friendlyError(err));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(onboardingDraftProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 56, 24, 28),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF050508),
                    Color(0xFF1E104A),
                    Color(0xFF1B4FE0),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => context.canPop() ? context.pop() : context.go('/welcome'),
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                      ),
                    ),
                    // Circular 3D SprintX logo + "Welcome to SprintXApp" handshake pill
                    Container(
                      width: 82,
                      height: 82,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF14B8A6).withValues(alpha: 0.40),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/logo_sprintx_3d_teal.jpg',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.handshake_rounded, color: Color(0xFF5EEAD4), size: 17),
                          SizedBox(width: 6),
                          Text(
                            'Welcome to SprintXApp',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Sign in to your\nAccount',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Enter your email and password to log in',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 24),
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Email', style: TextStyle(color: Colors.white, fontSize: 12)),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(hintText: 'you@example.com'),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty || !v.contains('@')) {
                                return 'Enter a valid email address';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Password',
                            style: TextStyle(color: Colors.white, fontSize: 12),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              hintText: '••••••••',
                              suffixIcon: IconButton(
                                onPressed: () =>
                                    setState(() => _obscurePassword = !_obscurePassword),
                                icon: Icon(
                                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                                ),
                              ),
                            ),
                            validator: (v) {
                              if (v == null || v.length < 6) {
                                return 'Password must be at least 6 characters';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Checkbox(
                                    value: draft.rememberMe,
                                    side: const BorderSide(color: Colors.white70),
                                    onChanged: (v) => ref
                                        .read(onboardingDraftProvider.notifier)
                                        .setRememberMe(v ?? false),
                                  ),
                                  const Text(
                                    'Remember me',
                                    style: TextStyle(color: Colors.white, fontSize: 12),
                                  ),
                                ],
                              ),
                              TextButton(
                                onPressed: () => context.push('/auth/forgot-password'),
                                child: const Text(
                                  'Forgot Password?',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: Column(
                children: [
                  const Text('Or', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Sign In'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: _isLoading ? null : _signInWithGoogle,
                    icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
                    label: const Text('Continue with Google'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: _isLoading ? null : _openMobileOtpSheet,
                    icon: const Icon(Icons.sms_outlined, color: AppColors.primaryBlue),
                    label: const Text('Continue with Mobile OTP'),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text("Don't Have an Account? "),
                      TextButton(
                        onPressed: () => context.push('/auth/register'),
                        child: const Text(
                          'Sign Up',
                          style: TextStyle(
                            color: AppColors.primaryBlue,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MobileOtpSheet extends StatefulWidget {
  const _MobileOtpSheet({
    required this.repo,
    required this.friendlyError,
  });

  final AuthRepository repo;
  final String Function(Object err) friendlyError;

  @override
  State<_MobileOtpSheet> createState() => _MobileOtpSheetState();
}

class _MobileOtpSheetState extends State<_MobileOtpSheet> {
  final _phoneCtrl = TextEditingController(text: '+91');
  final _otpCtrl = TextEditingController();
  ConfirmationResult? _webConfirmation;
  String? _nativeVerificationId;
  bool _codeSent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final phone = _phoneCtrl.text.trim();
    if (!phone.startsWith('+') || phone.length < 10) {
      setState(() => _error = 'Enter a valid mobile number with country code (e.g. +919876543210).');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (kIsWeb) {
        final confirmation = await widget.repo.sendMobileOtpWeb(phone);
        if (!mounted) return;
        setState(() {
          _webConfirmation = confirmation;
          _codeSent = true;
          _busy = false;
        });
      } else {
        await widget.repo.verifyMobileOtpNative(
          phoneNumber: phone,
          onCodeSent: (verificationId) {
            if (!mounted) return;
            setState(() {
              _nativeVerificationId = verificationId;
              _codeSent = true;
              _busy = false;
            });
          },
          onFailed: (err) {
            if (!mounted) return;
            setState(() {
              _error = widget.friendlyError(err);
              _busy = false;
            });
          },
          onAutoVerified: (session) {
            if (!mounted) return;
            Navigator.of(context).pop(session);
          },
        );
      }
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = widget.friendlyError(err);
        _busy = false;
      });
    }
  }

  Future<void> _verifyOtp() async {
    final code = _otpCtrl.text.trim();
    if (code.length < 6) {
      setState(() => _error = 'Enter the 6-digit OTP code.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final AuthUserSession session;
      if (kIsWeb) {
        final confirmation = _webConfirmation;
        if (confirmation == null) throw StateError('Request an OTP first.');
        session = await widget.repo.confirmMobileOtpWeb(
          confirmationResult: confirmation,
          smsCode: code,
        );
      } else {
        final verificationId = _nativeVerificationId;
        if (verificationId == null) throw StateError('Request an OTP first.');
        session = await widget.repo.confirmMobileOtpNative(
          verificationId: verificationId,
          smsCode: code,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(session);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = widget.friendlyError(err);
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign In with Mobile OTP')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _codeSent
                    ? 'Enter the 6-digit code sent to ${_phoneCtrl.text.trim()}.'
                    : 'Enter your mobile number with country code to receive a one-time passcode.',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _phoneCtrl,
                enabled: !_codeSent && !_busy,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Mobile Number',
                  hintText: '+919876543210',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              if (_codeSent) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: _otpCtrl,
                  enabled: !_busy,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(
                    labelText: '6-digit OTP',
                    hintText: '123456',
                    prefixIcon: Icon(Icons.pin_outlined),
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 13),
                ),
              ],
              const Spacer(),
              ElevatedButton(
                onPressed: _busy ? null : (_codeSent ? _verifyOtp : _sendOtp),
                child: _busy
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(_codeSent ? 'Verify & Sign In' : 'Send OTP'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
