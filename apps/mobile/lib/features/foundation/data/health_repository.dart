import 'package:dio/dio.dart';

/// Minimal DTO returned by `GET /api/v1/health`.
class HealthStatus {
  const HealthStatus({
    required this.status,
    required this.service,
    required this.environment,
    required this.version,
  });

  final String status;
  final String service;
  final String environment;
  final String version;

  factory HealthStatus.fromJson(Map<String, dynamic> json) {
    return HealthStatus(
      status: json['status'] as String? ?? 'unknown',
      service: json['service'] as String? ?? 'unknown',
      environment: json['environment'] as String? ?? 'unknown',
      version: json['version'] as String? ?? 'unknown',
    );
  }
}

class HealthRepository {
  const HealthRepository(this._dio);

  final Dio _dio;

  Future<HealthStatus> checkHealth() async {
    final response = await _dio.get<Map<String, dynamic>>('/health');
    final data = response.data;
    if (data == null) {
      throw const FormatException('Empty health response');
    }
    return HealthStatus.fromJson(data);
  }
}
