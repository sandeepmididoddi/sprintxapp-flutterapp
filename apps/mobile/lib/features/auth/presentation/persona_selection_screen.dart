import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../application/auth_providers.dart';
import '../data/auth_repository.dart';

/// Screen ID: `AUTH-MOB-014` — Persona selector using exact Figma chips (`screen_03` / `screen_07`).
class PersonaSelectionScreen extends ConsumerStatefulWidget {
  const PersonaSelectionScreen({super.key});

  @override
  ConsumerState<PersonaSelectionScreen> createState() => _PersonaSelectionScreenState();
}

class _PersonaSelectionScreenState extends ConsumerState<PersonaSelectionScreen> {
  bool _isSaving = false;

  Future<void> _submit() async {
    final draft = ref.read(onboardingDraftProvider);
    final persona = draft.primaryPersona;
    if (persona == null) return;

    final repo = ref.read(authRepositoryProvider);
    if (!repo.isReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Selected "$persona". Enable Firebase on this platform to submit.'),
        ),
      );
      context.go('/foundation');
      return;
    }

    setState(() => _isSaving = true);
    try {
      await repo.completeOnboarding(
        firstName: draft.firstName.isEmpty ? 'SprintX' : draft.firstName,
        lastName: draft.lastName.isEmpty ? 'Member' : draft.lastName,
        username: draft.username.isEmpty ? 'user_${DateTime.now().millisecondsSinceEpoch}' : draft.username,
        primaryPersona: persona,
        phoneNumber: draft.phoneNumber,
        dateOfBirth: draft.dateOfBirth,
      );
      if (!mounted) return;
      context.go('/foundation');
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.toString().replaceFirst('Bad state: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(onboardingDraftProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Choose Your Role')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Tell us how you participate in the SprintX ecosystem.',
                style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 10,
                runSpacing: 12,
                children: kSprintXPersonas.map((persona) {
                  final selected = draft.primaryPersona == persona;
                  return ChoiceChip(
                    label: Text(persona),
                    selected: selected,
                    selectedColor: AppColors.primaryBlue,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                    onSelected: (_) =>
                        ref.read(onboardingDraftProvider.notifier).selectPersona(persona),
                  );
                }).toList(),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: draft.primaryPersona == null || _isSaving ? null : _submit,
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
