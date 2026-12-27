import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/glass_widgets.dart';
import '../application/auth_providers.dart';
import '../data/auth_repository.dart';

/// Screen ID: `AUTH-MOB-014` — Choose Your Role
/// Upgraded with **Premium Glassmorphism + Soft Neumorphism + Mesh Gradient**,
/// centered frosted selection card, and lightweight scale/glow animations.
class PersonaSelectionScreen extends ConsumerStatefulWidget {
  const PersonaSelectionScreen({super.key});

  @override
  ConsumerState<PersonaSelectionScreen> createState() => _PersonaSelectionScreenState();
}

class _PersonaSelectionScreenState extends ConsumerState<PersonaSelectionScreen> {
  final _usernameCtrl = TextEditingController();
  bool _isSaving = false;
  bool _needsNewUsername = false;

  @override
  void initState() {
    super.initState();
    _usernameCtrl.text = ref.read(onboardingDraftProvider).username;
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    super.dispose();
  }

  String _friendlyError(Object err) {
    if (err is DioException) {
      final data = err.response?.data;
      if (data is Map && data['detail'] is String) {
        return data['detail'] as String;
      }
      if (err.response?.statusCode == 409) {
        return 'Username is already taken. Please pick another username.';
      }
      return 'Could not save your role right now. Please try again.';
    }
    return err.toString().replaceFirst('Bad state: ', '');
  }

  Future<void> _submit() async {
    final draft = ref.read(onboardingDraftProvider);
    final persona = draft.primaryPersona;
    if (persona == null) return;

    final repo = ref.read(authRepositoryProvider);
    // When arriving straight after Onboarding (before Sign In / Register),
    // save the selected role in draft state and proceed to Welcome.
    // Once the user signs in (Google / Email / OTP), their role is persisted automatically.
    if (!repo.isReady || !repo.isSignedIn) {
      context.go('/welcome');
      return;
    }

    final chosenUsername = _usernameCtrl.text.trim().isNotEmpty
        ? _usernameCtrl.text.trim()
        : (draft.username.isEmpty
            ? 'user_${DateTime.now().millisecondsSinceEpoch}'
            : draft.username);

    setState(() => _isSaving = true);
    try {
      await repo.completeOnboarding(
        firstName: draft.firstName.isEmpty ? 'SprintX' : draft.firstName,
        lastName: draft.lastName.isEmpty ? 'Member' : draft.lastName,
        username: chosenUsername,
        primaryPersona: persona,
        phoneNumber: draft.phoneNumber,
        dateOfBirth: draft.dateOfBirth,
      );
      if (!mounted) return;
      context.go('/home');
    } catch (err) {
      if (!mounted) return;
      if (err is DioException && err.response?.statusCode == 409) {
        setState(() => _needsNewUsername = true);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_friendlyError(err))),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(onboardingDraftProvider);
    final hasSelection = draft.primaryPersona != null;

    return Scaffold(
      backgroundColor: SprintXGlassColors.obsidian,
      body: MeshGradientBackdrop(
        forceDark: true,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: () => context.canPop() ? context.pop() : context.go('/welcome'),
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  ),
                ),
                const Spacer(),
                GlassContainer(
                  forceDark: true,
                  borderRadius: 28,
                  blurSigma: 18,
                  padding: const EdgeInsets.fromLTRB(22, 28, 22, 26),
                  tintColor: const Color(0xFF0B0B16).withValues(alpha: 0.44),
                  borderColor: Colors.white.withValues(alpha: 0.26),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [
                              SprintXGlassColors.sprintXPurple,
                              SprintXGlassColors.electricBlue,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: SprintXGlassColors.sprintXPurple.withValues(alpha: 0.45),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.groups_rounded, color: Colors.white, size: 26),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Choose Your Role',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Tell us how you participate in the SprintX ecosystem.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFFB8B8CC),
                          fontSize: 13.5,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Wrap(
                        spacing: 10,
                        runSpacing: 12,
                        alignment: WrapAlignment.center,
                        children: kSprintXPersonas.map((persona) {
                          final selected = draft.primaryPersona == persona;
                          return _GlassRoleChip(
                            label: persona,
                            selected: selected,
                            onTap: () =>
                                ref.read(onboardingDraftProvider.notifier).selectPersona(persona),
                          );
                        }).toList(),
                      ),
                      if (_needsNewUsername) ...[
                        const SizedBox(height: 20),
                        TextField(
                          controller: _usernameCtrl,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            labelText: 'Choose a different username',
                            labelStyle: const TextStyle(color: Color(0xFFD1D5DB)),
                            helperText: 'Your previous username is already taken.',
                            helperStyle: const TextStyle(color: Color(0xFFFCA5A5)),
                            filled: true,
                            fillColor: Colors.white.withValues(alpha: 0.08),
                            prefixIcon: const Icon(
                              Icons.alternate_email_rounded,
                              color: Colors.white70,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.22)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.22)),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Spacer(),
                Opacity(
                  opacity: hasSelection && !_isSaving ? 1.0 : 0.45,
                  child: _isSaving
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: CircularProgressIndicator(color: Colors.white),
                        )
                      : NeumorphicPillButton(
                          label: 'Continue',
                          onPressed: hasSelection ? _submit : null,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassRoleChip extends StatelessWidget {
  const _GlassRoleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: selected ? 1.05 : 1.0,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: selected
                ? const LinearGradient(
                    colors: [
                      SprintXGlassColors.sprintXPurple,
                      SprintXGlassColors.electricBlue,
                    ],
                  )
                : null,
            color: selected ? null : Colors.white.withValues(alpha: 0.08),
            border: Border.all(
              color: selected
                  ? Colors.white.withValues(alpha: 0.55)
                  : Colors.white.withValues(alpha: 0.16),
              width: selected ? 1.3 : 1.0,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: SprintXGlassColors.sprintXPurple.withValues(alpha: 0.45),
                      blurRadius: 16,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 15),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
