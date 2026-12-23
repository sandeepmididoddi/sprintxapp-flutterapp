import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sprintx_mobile/app.dart';
import 'package:sprintx_mobile/features/foundation/application/health_provider.dart';
import 'package:sprintx_mobile/features/foundation/data/health_repository.dart';

void main() {
  testWidgets('Foundation screen renders brand info and healthy API state', (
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
        child: const SprintXApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('SprintX Global Systems'), findsOneWidget);
    expect(
      find.text("Inspire. Innovate. Impact. Initiate. Start's Here."),
      findsOneWidget,
    );
    expect(find.text('API status: ok (sprintx-api v0.1.0)'), findsOneWidget);
  });

  testWidgets('Foundation screen handles API error state gracefully', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiHealthProvider.overrideWith(
            (ref) async => throw Exception('offline'),
          ),
        ],
        child: const SprintXApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(
      find.text(
        'API status: unreachable (start services/api locally to verify)',
      ),
      findsOneWidget,
    );
    expect(find.text('Retry health check'), findsOneWidget);
  });
}
