import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glass_widgets.dart';
import '../application/auth_providers.dart';
import '../data/auth_repository.dart';

/// Screen ID: `AUTH-MOB-009` — Create Your Account (`screen_02.png`).
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  DateTime? _dob;
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _username.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 22, 1, 1),
      firstDate: DateTime(1920),
      lastDate: DateTime(2040, 12, 31),
      builder: (ctx, child) {
        final baseTheme = ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF7C3AED),
            onPrimary: Colors.white,
            surface: Colors.transparent,
            onSurface: Colors.white,
          ),
          datePickerTheme: DatePickerThemeData(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            headerForegroundColor: Colors.white,
            headerHeadlineStyle: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
            weekdayStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
              fontWeight: FontWeight.w600,
            ),
            dayStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
            dividerColor: Colors.white.withValues(alpha: 0.14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFC4B5FD),
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        );
        return Theme(
          data: baseTheme,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
              child: GlassContainer(
                forceDark: true,
                borderRadius: 28,
                blurSigma: 22,
                tintColor: const Color(0xFF0A0A14).withValues(alpha: 0.62),
                borderColor: Colors.white.withValues(alpha: 0.28),
                child: Material(
                  type: MaterialType.transparency,
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
    if (picked != null) {
      setState(() => _dob = picked);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    ref.read(onboardingDraftProvider.notifier).saveRegistration(
          firstName: _firstName.text,
          lastName: _lastName.text,
          username: _username.text,
          email: _email.text,
          phoneNumber: _phone.text,
          dateOfBirth: _dob,
        );

    final repo = ref.read(authRepositoryProvider);
    if (!repo.isReady) {
      context.push('/onboarding/persona');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await repo.registerWithEmail(
        email: _email.text,
        password: _password.text,
        displayName: '${_firstName.text.trim()} ${_lastName.text.trim()}'.trim(),
      );
      if (!mounted) return;
      context.push('/onboarding/persona');
    } on FirebaseAuthException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.message ?? 'Registration failed (${err.code}).')),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.toString().replaceFirst('Bad state: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _glassInput({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.22)),
    );
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70, fontSize: 13),
      prefixIcon: Icon(icon, size: 19, color: const Color(0xFFC4B5FD)),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.08),
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFA78BFA), width: 1.5),
      ),
      errorStyle: const TextStyle(color: Color(0xFFFCA5A5)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dobText = _dob == null
        ? 'DD/MM/YYYY'
        : '${_dob!.day.toString().padLeft(2, '0')}/${_dob!.month.toString().padLeft(2, '0')}/${_dob!.year}';

    return Scaffold(
      backgroundColor: SprintXGlassColors.obsidian,
      body: MeshGradientBackdrop(
        forceDark: true,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => context.canPop() ? context.pop() : context.go('/welcome'),
                      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 6),
                  GlassContainer(
                    forceDark: true,
                    borderRadius: 28,
                    blurSigma: 18,
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                    tintColor: const Color(0xFF0B0B16).withValues(alpha: 0.42),
                    borderColor: Colors.white.withValues(alpha: 0.26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [Color(0xFFA78BFA), AppColors.accentPink],
                          ).createShader(bounds),
                          child: const Text(
                            'Create Your Account',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Create an Account to Get Started Now',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70, fontSize: 12.5),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Already Have an Account? ',
                              style: TextStyle(fontSize: 12, color: Colors.white70),
                            ),
                            TextButton(
                              onPressed: () => context.push('/auth/sign-in'),
                              child: const Text(
                                'Login',
                                style: TextStyle(
                                  color: Color(0xFFA78BFA),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _firstName,
                                style: const TextStyle(color: Colors.white),
                                decoration: _glassInput(
                                  label: 'First Name',
                                  icon: Icons.person_outline_rounded,
                                ),
                                validator: (v) =>
                                    v == null || v.trim().isEmpty ? 'Required' : null,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: _lastName,
                                style: const TextStyle(color: Colors.white),
                                decoration: _glassInput(
                                  label: 'Last Name',
                                  icon: Icons.person_outline_rounded,
                                ),
                                validator: (v) =>
                                    v == null || v.trim().isEmpty ? 'Required' : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _username,
                          style: const TextStyle(color: Colors.white),
                          decoration: _glassInput(
                            label: 'Username',
                            icon: Icons.alternate_email_rounded,
                          ),
                          validator: (v) =>
                              v == null || v.trim().length < 3 ? 'Min 3 characters' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          style: const TextStyle(color: Colors.white),
                          decoration: _glassInput(
                            label: 'Email',
                            icon: Icons.mail_outline_rounded,
                          ),
                          validator: (v) =>
                              v == null || !v.contains('@') ? 'Enter a valid email' : null,
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: _pickDob,
                          borderRadius: BorderRadius.circular(14),
                          child: InputDecorator(
                            decoration: _glassInput(
                              label: 'Date Of Birth',
                              icon: Icons.calendar_today_rounded,
                            ),
                            child: Text(
                              dobText,
                              style: TextStyle(
                                color: _dob == null ? Colors.white54 : Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _phone,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                          ],
                          style: const TextStyle(color: Colors.white),
                          decoration: _glassInput(
                            label: 'Phone Number',
                            icon: Icons.phone_android_rounded,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _password,
                          obscureText: _obscurePassword,
                          style: const TextStyle(color: Colors.white),
                          decoration: _glassInput(
                            label: 'Set Your Password',
                            icon: Icons.lock_outline_rounded,
                            suffixIcon: IconButton(
                              onPressed: () =>
                                  setState(() => _obscurePassword = !_obscurePassword),
                              icon: Icon(
                                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                                color: Colors.white70,
                              ),
                            ),
                          ),
                          validator: (v) => v == null || v.length < 6 ? 'Min 6 characters' : null,
                        ),
                        const SizedBox(height: 22),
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
                              : const Text('Register'),
                        ),
                      ],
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
