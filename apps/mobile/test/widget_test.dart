import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sprintx_mobile/app.dart';
import 'package:sprintx_mobile/features/comm/presentation/chat_screen.dart';
import 'package:sprintx_mobile/features/comm/presentation/notifications_screen.dart';
import 'package:sprintx_mobile/features/foundation/application/health_provider.dart';
import 'package:sprintx_mobile/features/foundation/data/health_repository.dart';
import 'package:sprintx_mobile/features/foundation/presentation/foundation_screen.dart';
import 'package:sprintx_mobile/features/social/presentation/main_shell_screen.dart';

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

    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pump();
    expect(find.text('Enter a valid email address'), findsOneWidget);
  });

  testWidgets('Main 5-tab social shell switches tabs and opens Sprint pitch', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: MainShellScreen())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Trending Articles'), findsOneWidget);
    expect(find.text('AI - Innovation Massive Fund Investments'), findsOneWidget);

    // Switch to Explore
    await tester.tap(find.text('Explore'));
    await tester.pumpAndSettle();
    expect(find.text('RECOMMENDED'), findsOneWidget);

    // Switch to Profile & open Sprint pitch sheet
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('SPRINTX GOAL FOR YOUR INNOVATION'), findsOneWidget);
    await tester.tap(find.text("India's first AI Robot Lab Innovation"));
    await tester.pumpAndSettle();
    expect(find.text('The Problem?'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Pitchdeck File'),
      find.byType(ListView).last,
      const Offset(0, -150),
    );
    expect(find.text('Pitchdeck File'), findsOneWidget);
  });

  testWidgets('Notifications tabs & Accept action and Chat send work', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: NotificationsScreen())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Accept'), findsOneWidget);
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(find.text('Marked Accepted'), findsOneWidget);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: ChatScreen())),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'See you at T-Hub!');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(find.text('See you at T-Hub!'), findsOneWidget);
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
