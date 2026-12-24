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

  testWidgets('New Home, Explore (Articles + Connections), and Settings themes work', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: MainShellScreen())),
    );
    await tester.pumpAndSettle();

    // Home screen 3-slide themed carousel + Startup Jobs at bottom
    expect(find.text('Inspire'), findsOneWidget);
    expect(find.text('Innovate'), findsOneWidget);
    expect(find.text('Initiate'), findsOneWidget);
    expect(find.text('Impact'), findsOneWidget);

    final carousel = find.byType(PageView);
    await tester.drag(carousel, const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('4i Path in SprintX'), findsOneWidget);

    await tester.drag(carousel, const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text("India's Startup\nEcosystem, Connected"), findsOneWidget);

    expect(find.text('Trending in SprintX'), findsOneWidget);
    expect(find.text('GreenCharge'), findsOneWidget);
    expect(find.text('Startup Jobs'), findsOneWidget);

    // 2nd bottom tab is Option B (`4i Path`)
    await tester.tap(find.byTooltip('4i Path'));
    await tester.pumpAndSettle();
    expect(find.text('4i Path in SprintX'), findsOneWidget);
    expect(find.text('Inspire'), findsOneWidget);
    expect(find.text('Innovate'), findsOneWidget);
    expect(find.text('Initiate'), findsOneWidget);
    expect(find.text('Impact'), findsOneWidget);

    // 4th bottom tab is renamed NC and hosts Communities
    await tester.tap(find.byTooltip('NC'));
    await tester.pumpAndSettle();
    expect(find.text('NC · Communities'), findsOneWidget);
    expect(find.text('SprintX.Com Joint Community'), findsOneWidget);

    // Explore has BOTH Trending Articles AND Connections
    await tester.tap(find.byTooltip('Explore'));
    await tester.pumpAndSettle();
    expect(find.text('Trending Articles'), findsOneWidget);
    expect(find.text('Connections'), findsOneWidget);
    expect(find.text('AI - Innovation Massive Fund Investments'), findsOneWidget);

    await tester.tap(find.text('Connections'));
    await tester.pumpAndSettle();
    expect(find.textContaining('RECOMMENDED'), findsOneWidget);
    expect(find.textContaining('YOUR CONNECTIONS'), findsOneWidget);

    // Profile -> Sprint pitch sheet + Settings & Theme presets
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('SPRINTX GOAL FOR YOUR INNOVATION'), findsOneWidget);

    await tester.tap(find.byTooltip('Settings & Themes'));
    await tester.pumpAndSettle();
    expect(find.text('Theme Mode'), findsOneWidget);
    expect(find.text('Color Theme Preset'), findsOneWidget);
    expect(find.text('Emerald'), findsOneWidget);
    expect(find.text('Aurora'), findsOneWidget);
  });

  testWidgets('Events flow opens checkout and displays opaque QR ticket', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: MainShellScreen())),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Events'));
    await tester.pumpAndSettle();

    expect(find.text('Upcoming Events'), findsOneWidget);
    await tester.tap(find.text('AI & Robotics Innovation @T-Hub Hyd'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('BUY TICKET · ₹192.50'));
    await tester.pumpAndSettle();
    expect(find.text('Checkout via Razorpay'), findsOneWidget);

    await tester.tap(find.text('Confirm Preview Booking'));
    await tester.pumpAndSettle();
    expect(find.text('Your Booking is confirmed'), findsOneWidget);
    expect(find.text('Opaque token: spx_tkt_preview_only'), findsOneWidget);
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
