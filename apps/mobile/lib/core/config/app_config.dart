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
    return const AppConfig(
      environment: String.fromEnvironment(
        'ENVIRONMENT',
        defaultValue: 'local',
      ),
      apiBaseUrl: String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://localhost:8000/api/v1',
      ),
    );
  }
}
