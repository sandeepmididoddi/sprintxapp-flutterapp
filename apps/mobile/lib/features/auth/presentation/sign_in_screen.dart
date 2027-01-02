import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glass_widgets.dart';
import '../application/auth_providers.dart';
import '../data/auth_repository.dart';
import '../../../core/widgets/sprintx_alert_toast.dart';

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
    showSprintXSnack(context, message);
  }

  String _friendlyError(Object err) {
    if (err is FirebaseAuthException) {
      if (err.code == 'unauthorized-domain') {
        return 'Domain not authorized in Firebase. Use http://localhost:8080 or add 127.0.0.1 in Firebase Console → Authentication → Settings → Authorized domains.';
      }
      if (err.code == 'operation-not-allowed') {
        final msg = (err.message ?? '').toLowerCase();
        if (msg.contains('region')) {
          return 'SMS region blocked! Enable India (+91) in Firebase Console → Authentication → Settings → SMS region policy (Allowlist), then Save.';
        }
        return 'This sign-in provider is not enabled yet in Firebase Console (sprintx-dev → Authentication → Sign-in method).';
      }
      if (err.code == 'billing-not-enabled') {
        return 'Real SMS requires Firebase Blaze plan (or add test phone numbers under Authentication → Sign-in method → Phone).';
      }
      if (err.code == 'app-not-authorized' || err.code == 'missing-client-identifier') {
        return 'Android app not authorized for OTP. Add SHA-1 & SHA-256 fingerprints in Firebase Project Settings and re-download google-services.json.';
      }
      return err.message ?? 'Authentication failed (${err.code}).';
    }
    if (err is DioException) {
      final data = err.response?.data;
      if (data is Map) {
        if (data['detail'] is String) return data['detail'] as String;
        final errObj = data['error'];
        if (errObj is Map && errObj['message'] is String) {
          return errObj['message'] as String;
        }
      }
      final code = err.response?.statusCode;
      if (code != null) {
        return 'Authentication server error (HTTP $code). Please retry.';
      }
      return 'Unable to reach SprintX API. Check that the backend server is running.';
    }
    return err.toString().replaceFirst('Bad state: ', '');
  }

  Future<void> _routeAfterAuth(AuthUserSession session, AuthRepository repo) async {
    if (session.onboardingCompleted) {
      if (mounted) context.go('/home');
      return;
    }
    final draft = ref.read(onboardingDraftProvider);
    final persona = draft.primaryPersona;
    // If user already chose a role right after Onboarding, persist it automatically!
    if (persona != null) {
      final rawName = (repo.currentDisplayName ?? '').trim();
      final parts = rawName.isNotEmpty ? rawName.split(RegExp(r'\s+')) : <String>[];
      final firstName = draft.firstName.isNotEmpty
          ? draft.firstName
          : (parts.isNotEmpty ? parts.first : 'SprintX');
      final lastName = draft.lastName.isNotEmpty
          ? draft.lastName
          : (parts.length > 1 ? parts.sublist(1).join(' ') : 'Member');
      final emailPrefix = (repo.currentEmail ?? _emailController.text).split('@').first;
      final cleanPrefix = emailPrefix.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '').toLowerCase();
      final username = draft.username.isNotEmpty
          ? draft.username
          : '${cleanPrefix.isNotEmpty ? cleanPrefix : 'sprintx'}_${DateTime.now().millisecondsSinceEpoch % 10000}';
      try {
        await repo.completeOnboarding(
          firstName: firstName,
          lastName: lastName,
          username: username,
          primaryPersona: persona,
          phoneNumber: draft.phoneNumber,
          dateOfBirth: draft.dateOfBirth,
        );
        if (!mounted) return;
        context.go('/home');
        return;
      } catch (_) {
        // Fall through to Choose Your Role screen so user can fix username/retry.
      }
    }
    if (mounted) context.go('/onboarding/persona');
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
    await _routeAfterAuth(session, repo);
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
      await _routeAfterAuth(session, repo);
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
      await _routeAfterAuth(session, repo);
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
      backgroundColor: SprintXGlassColors.opaqueCanvas(Theme.of(context).brightness),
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
                          'assets/images/logo_sprintx_swoosh.png',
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
                            decoration: const InputDecoration(
                              hintText: 'you@example.com',
                              prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                            ),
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
                              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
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
                    icon: const _GoogleGIcon(size: 20),
                    label: const Text('Continue with Google'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: _isLoading ? null : _openMobileOtpSheet,
                    icon: const Icon(
                      Icons.phonelink_lock_rounded,
                      size: 20,
                      color: AppColors.primaryBlue,
                    ),
                    label: const Text('Continue with Mobile OTP'),
                  ),
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Row(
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

class _GoogleGIcon extends StatelessWidget {
  const _GoogleGIcon({this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _GoogleGPainter(),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.21;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, s - stroke, s - stroke);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Red top arc
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.4, 1.85, false, paint);
    // Yellow left arc
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.35, 1.55, false, paint);
    // Green bottom arc
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.72, 1.65, false, paint);
    // Blue right arc + horizontal bar
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.05, 0.80, false, paint);
    canvas.drawLine(
      Offset(s * 0.50, s * 0.50),
      Offset(s * 0.98, s * 0.50),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.24)),
    );
    final focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFA78BFA), width: 1.5),
    );

    return Scaffold(
      backgroundColor: SprintXGlassColors.obsidian,
      body: MeshGradientBackdrop(
        forceDark: true,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 12),
                GlassContainer(
                  forceDark: true,
                  borderRadius: 28,
                  blurSigma: 18,
                  padding: const EdgeInsets.fromLTRB(22, 26, 22, 26),
                  tintColor: const Color(0xFF0B0B16).withValues(alpha: 0.42),
                  borderColor: Colors.white.withValues(alpha: 0.26),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [
                                SprintXGlassColors.sprintXPurple,
                                SprintXGlassColors.electricBlue,
                              ],
                            ),
                          ),
                          child: const Icon(
                            Icons.phonelink_lock_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Sign In with Mobile OTP',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _codeSent
                            ? 'Enter the 6-digit code sent to ${_phoneCtrl.text.trim()}.'
                            : 'Enter your mobile number with country code to receive a one-time passcode.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      const SizedBox(height: 22),
                      TextField(
                        controller: _phoneCtrl,
                        enabled: !_codeSent && !_busy,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'Mobile Number',
                          labelStyle: const TextStyle(color: Colors.white70),
                          hintText: '+919876543210',
                          hintStyle: const TextStyle(color: Colors.white38),
                          prefixIcon: const Icon(
                            Icons.phone_android_rounded,
                            color: Color(0xFFC4B5FD),
                          ),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.08),
                          enabledBorder: inputBorder,
                          focusedBorder: focusedBorder,
                          border: inputBorder,
                        ),
                      ),
                      if (_codeSent) ...[
                        const SizedBox(height: 14),
                        TextField(
                          controller: _otpCtrl,
                          enabled: !_busy,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          style: const TextStyle(color: Colors.white, letterSpacing: 4),
                          decoration: InputDecoration(
                            labelText: '6-digit OTP',
                            labelStyle: const TextStyle(color: Colors.white70),
                            hintText: '123456',
                            hintStyle: const TextStyle(color: Colors.white38),
                            counterStyle: const TextStyle(color: Colors.white54),
                            prefixIcon: const Icon(
                              Icons.pin_outlined,
                              color: Color(0xFF34D399),
                            ),
                            filled: true,
                            fillColor: Colors.white.withValues(alpha: 0.08),
                            enabledBorder: inputBorder,
                            focusedBorder: focusedBorder,
                            border: inputBorder,
                          ),
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 13),
                        ),
                      ],
                    ],
                  ),
                ),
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
      ),
    );
  }
}
