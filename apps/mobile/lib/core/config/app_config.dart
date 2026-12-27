import 'package:flutter/foundation.dart';

/// Runtime configuration supplied via `--dart-define`.
///
/// Never hardcode production API URLs or secrets in source code.
class AppConfig {
  const AppConfig({
    required this.environment,
    required this.apiBaseUrl,
  });

  final String environment;
  final String apiBaseUrl;

  factory AppConfig.fromEnvironment() {
    const envUrl = String.fromEnvironment('API_BASE_URL');
    final resolvedUrl = envUrl.isNotEmpty
        ? envUrl
        : (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
            // Android emulator reaches host Mac localhost via 10.0.2.2.
            ? 'http://10.0.2.2:8000/api/v1'
            : 'http://localhost:8000/api/v1';

    return AppConfig(
      environment: const String.fromEnvironment(
        'ENVIRONMENT',
        defaultValue: 'local',
      ),
      apiBaseUrl: resolvedUrl,
    );
  }
}
