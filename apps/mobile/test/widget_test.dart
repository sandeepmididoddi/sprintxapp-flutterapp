import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sprintx_mobile/app.dart';
import 'package:sprintx_mobile/features/foundation/application/health_provider.dart';
import 'package:sprintx_mobile/features/foundation/data/health_repository.dart';
import 'package:sprintx_mobile/features/foundation/presentation/foundation_screen.dart';

void main() {
  testWidgets('Splash navigates through onboarding to Welcome screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: SprintXApp()),
    );
    await tester.pumpAndSettle();

    expect(find.text('SprintX'), findsOneWidget);
    expect(find.text('"Where Startups Take\nFlight! Worldwide"'), findsOneWidget);

    await tester.tap(find.byTooltip('Continue to onboarding'));
    await tester.pumpAndSettle();

    expect(find.text('Skip >>'), findsOneWidget);
    await tester.tap(find.text('Skip >>'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome To SprintX'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });

  testWidgets('Sign In screen validates fields cleanly', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: SprintXApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Continue to onboarding'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip >>'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Sign in to your\nAccount'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with Facebook'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pump();
    expect(find.text('Enter a valid email address'), findsOneWidget);
  });

  testWidgets('Foundation screen still renders healthy API state', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiHealthProvider.overrideWith(
            (ref) async => const HealthStatus(
              status: 'ok',
              service: 'sprintx-api',
              environment: 'test',
              version: '0.1.0',
            ),
          ),
        ],
        child: const MaterialApp(home: FoundationScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('API status: ok (sprintx-api v0.1.0)'), findsOneWidget);
  });
}
