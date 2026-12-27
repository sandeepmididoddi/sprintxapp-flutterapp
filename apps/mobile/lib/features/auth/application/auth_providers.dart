import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Exact persona chips extracted from SprintX Figma mockups (`screen_03` / `screen_07`).
const List<String> kSprintXPersonas = [
  'Founder',
  'Investor',
  'Mentor',
  'Venture Capitalist (VC)',
  'Angel Investor',
  'Accelerator/Incubator',
  'Corporate Innovator',
  'Student/Researcher',
  'Entrepreneur',
];

class OnboardingDraft {
  const OnboardingDraft({
    this.firstName = '',
    this.lastName = '',
    this.username = '',
    this.email = '',
    this.phoneNumber = '',
    this.dateOfBirth,
    this.primaryPersona,
    this.avatarKey,
    this.coverKey,
    this.rememberMe = false,
  });

  final String firstName;
  final String lastName;
  final String username;
  final String email;
  final String phoneNumber;
  final DateTime? dateOfBirth;
  final String? primaryPersona;
  final String? avatarKey;
  final String? coverKey;
  final bool rememberMe;

  String get maskedEmail {
    final parts = email.split('@');
    if (parts.length != 2 || parts[0].isEmpty) return 'you@example.com';
    final local = parts[0];
    final prefix = local.length > 3 ? local.substring(0, 3) : local.substring(0, 1);
    return '$prefix****@${parts[1]}';
  }

  OnboardingDraft copyWith({
    String? firstName,
    String? lastName,
    String? username,
    String? email,
    String? phoneNumber,
    DateTime? dateOfBirth,
    String? primaryPersona,
    String? avatarKey,
    String? coverKey,
    bool? rememberMe,
  }) {
    return OnboardingDraft(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      username: username ?? this.username,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      primaryPersona: primaryPersona ?? this.primaryPersona,
      avatarKey: avatarKey ?? this.avatarKey,
      coverKey: coverKey ?? this.coverKey,
      rememberMe: rememberMe ?? this.rememberMe,
    );
  }
}

class OnboardingDraftNotifier extends Notifier<OnboardingDraft> {
  @override
  OnboardingDraft build() => const OnboardingDraft();

  void updateEmail(String email) => state = state.copyWith(email: email.trim());

  void setRememberMe(bool value) => state = state.copyWith(rememberMe: value);

  void saveRegistration({
    required String firstName,
    required String lastName,
    required String username,
    required String email,
    required String phoneNumber,
    DateTime? dateOfBirth,
  }) {
    state = state.copyWith(
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      username: username.trim(),
      email: email.trim(),
      phoneNumber: phoneNumber.trim(),
      dateOfBirth: dateOfBirth,
    );
  }

  void selectPersona(String persona) {
    state = state.copyWith(primaryPersona: persona);
  }

  void selectAvatar(String avatarKey) {
    state = state.copyWith(avatarKey: avatarKey);
  }

  void selectCover(String coverKey) {
    state = state.copyWith(coverKey: coverKey);
  }
}

final onboardingDraftProvider =
    NotifierProvider<OnboardingDraftNotifier, OnboardingDraft>(
  OnboardingDraftNotifier.new,
);
