import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../application/health_provider.dart';

/// Screen ID: `FND-MOB-001` — Phase 1 Foundation shell.
///
/// Renders environment metadata and verifies connectivity to `/api/v1/health`
/// without inventing unapproved product UI.
class FoundationScreen extends ConsumerWidget {
  const FoundationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final healthAsync = ref.watch(apiHealthProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('SprintX'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SprintX Global Systems',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                "Inspire. Innovate. Impact. Initiate. Start's Here.",
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Phase 1 — Foundation',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text('Environment: ${config.environment}'),
                      const SizedBox(height: 12),
                      healthAsync.when(
                        data: (health) => Text(
                          'API status: ${health.status} (${health.service} v${health.version})',
                        ),
                        loading: () => const Row(
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 8),
                            Text('Checking API health...'),
                          ],
                        ),
                        error: (error, stackTrace) => const Text(
                          'API status: unreachable (start services/api locally to verify)',
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => ref.invalidate(apiHealthProvider),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry health check'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
