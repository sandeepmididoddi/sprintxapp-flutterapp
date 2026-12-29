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
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('SprintX'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('"Where Startups Take\nFlight! Worldwide"'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('Skip >>'), findsOneWidget);
    await tester.tap(find.text('Skip >>'));
    await tester.pumpAndSettle();

    expect(find.text('Choose Your Role'), findsOneWidget);
    await tester.tap(find.text('Founder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome To SprintX'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });

  testWidgets('Sign In screen validates fields cleanly', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: SprintXApp()),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip >>'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Founder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Sign in to your\nAccount'), findsOneWidget);
    expect(find.text('Welcome to SprintXApp'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);

    final signInBtn = find.widgetWithText(ElevatedButton, 'Sign In');
    await tester.ensureVisible(signInBtn);
    await tester.pumpAndSettle();
    await tester.tap(signInBtn);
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
    expect(find.text('4i Path in SprintX'), findsAtLeastNWidgets(1));
    expect(find.text('01 · Inspire'), findsOneWidget);
    expect(find.text('04 · Impact'), findsOneWidget);

    await tester.drag(carousel, const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text("India's Startup\nEcosystem, Connected"), findsOneWidget);

    expect(find.text('Trending in SprintX'), findsOneWidget);
    expect(find.text('GreenCharge'), findsOneWidget);
    expect(find.text('4i Path in SprintX'), findsAtLeastNWidgets(1));
    expect(find.text('01 · Inspire'), findsOneWidget);
    expect(find.text('04 · Impact'), findsOneWidget);
    expect(find.text('Startup Jobs'), findsOneWidget);
    expect(find.text('sprintxapp'), findsOneWidget);

    // 4i Path tab is removed from bottom nav; section lives on Home with Refer link
    expect(find.byTooltip('4i Path'), findsNothing);
    final referBtn = find.text('Refer');
    await tester.ensureVisible(referBtn);
    await tester.pumpAndSettle();
    await tester.tap(referBtn);
    await tester.pump();
    expect(find.textContaining('Referral link copied:'), findsOneWidget);

    // Tapping a Startup Job opens the centered transparent glass popup dialog
    final jobCard = find.text('Battery Systems Engineer');
    await tester.ensureVisible(jobCard);
    await tester.pumpAndSettle();
    await tester.tap(jobCard);
    await tester.pumpAndSettle();
    expect(find.text('Role Overview'), findsOneWidget);
    expect(find.text('Posted by GreenCharge'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // Hubs quick tile opens dedicated Nearby Hubs & Accelerators with map (no Events tab)
    final hubsTile = find.text('Hubs');
    await tester.ensureVisible(hubsTile);
    await tester.pumpAndSettle();
    await tester.tap(hubsTile);
    await tester.pumpAndSettle();
    expect(find.text('Nearby Hubs & Accelerators'), findsOneWidget);
    expect(find.text('Nearby Accelerators & Hubs Map'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Investors quick tile opens Nearby Interested Investors with filters
    await tester.tap(find.text('Investors'));
    await tester.pumpAndSettle();
    expect(find.text('Nearby Interested Investors'), findsOneWidget);
    expect(find.text('Meera Krishnan'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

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

    // Create tab shows full inline Thread cards with Like/Comment/Share/Save (no popup)
    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    expect(find.text('New Thread'), findsOneWidget);
    expect(find.text('RECENT THREADS'), findsOneWidget);
    expect(find.text('Share'), findsWidgets);
    expect(find.text('Save'), findsWidgets);

    // 5th bottom tab is now Menu (3-lines drawer); Profile opens from Menu or top-right avatar
    expect(find.byTooltip('Profile'), findsNothing);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Settings & Themes'), findsOneWidget);
    await tester.tap(find.text('My Profile'));
    await tester.pumpAndSettle();
    expect(find.text('SPRINTX GOAL FOR YOUR INNOVATION'), findsOneWidget);

    await tester.tap(find.byTooltip('Settings & Themes'));
    await tester.pumpAndSettle();
    expect(find.text('Search settings'), findsOneWidget);
    expect(find.text('Plan & Subscription'), findsOneWidget);
    await tester.tap(find.text('Appearance & Themes'));
    await tester.pumpAndSettle();
    expect(find.text('Theme Mode'), findsOneWidget);
    expect(find.text('Color Preset'), findsOneWidget);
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

    await tester.tap(find.text('BUY TICKET →'));
    await tester.pumpAndSettle();
    expect(find.text('Payments'), findsOneWidget);
    expect(find.text('ONE-TIME ONLY · NO AUTOPAY'), findsOneWidget);
    expect(find.text('Google Pay'), findsOneWidget);
    expect(find.text('PhonePe'), findsOneWidget);

    await tester.tap(find.textContaining('Next · Review'));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 · Review & Pay'), findsOneWidget);
    expect(
      find.text('Strictly One-Time Payment · Zero AutoPay / Mandate'),
      findsOneWidget,
    );

    await tester.tap(find.textContaining('Confirm'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Payment completed in'), findsOneWidget);

    await tester.tap(find.textContaining('Done'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Ticket & Invoice'), findsOneWidget);
    expect(find.text('Zero PII or payment data encoded inside QR'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Download PDF'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Download PDF'), findsOneWidget);
    expect(find.text('Email Invoice'), findsOneWidget);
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
