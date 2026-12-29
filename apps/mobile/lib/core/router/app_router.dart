import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/email_verification_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/onboarding_carousel_screen.dart';
import '../../features/auth/presentation/persona_selection_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/reset_password_screen.dart';
import '../../features/auth/presentation/sign_in_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/auth/presentation/welcome_screen.dart';
import '../../features/foundation/presentation/foundation_screen.dart';
import '../../features/mentors/presentation/mentor_profile_setup_screen.dart';
import '../../features/payments/domain/payment_methods_models.dart';
import '../../features/payments/presentation/add_new_card_screen.dart';
import '../../features/payments/presentation/payment_methods_screen.dart';
import '../../features/social/presentation/main_shell_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingCarouselScreen(),
      ),
      GoRoute(
        path: '/welcome',
        name: 'welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/auth/sign-in',
        name: 'sign-in',
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: '/auth/register',
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/auth/forgot-password',
        name: 'forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/auth/verify-email',
        name: 'verify-email',
        builder: (context, state) => const EmailVerificationScreen(),
      ),
      GoRoute(
        path: '/auth/reset-password',
        name: 'reset-password',
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: '/onboarding/persona',
        name: 'onboarding-persona',
        builder: (context, state) => const PersonaSelectionScreen(),
      ),
      GoRoute(
        path: '/home',
        name: 'home',
        builder: (context, state) => const MainShellScreen(),
      ),
      GoRoute(
        path: '/foundation',
        name: 'foundation',
        builder: (context, state) => const FoundationScreen(),
      ),
      // Deep link entry: sprintx://mentor/setup?ref=MNT-2026-...&token=...
      GoRoute(
        path: '/mentor/setup',
        name: 'mentor-setup',
        builder: (context, state) => MentorProfileSetupScreen(
          application: {
            'reference_code': state.uri.queryParameters['ref'] ?? '',
            'setup_token': state.uri.queryParameters['token'] ?? '',
          },
        ),
      ),
      GoRoute(
        path: '/payments/methods',
        name: 'payment-methods',
        builder: (context, state) {
          final extra = state.extra;
          final intent = extra is PaymentIntent
              ? extra
              : const PaymentIntent(
                  purpose: PaymentPurpose.manage,
                  title: 'Payment Methods & Billing',
                  subtitle: 'Manage RBI-tokenized cards, UPI & country',
                );
          return PaymentMethodsScreen(intent: intent);
        },
      ),
      GoRoute(
        path: '/payments/cards/add',
        name: 'payment-add-card',
        builder: (context, state) => const AddNewCardScreen(),
      ),
    ],
  );
});
