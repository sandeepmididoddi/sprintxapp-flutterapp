import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../data/health_repository.dart';

final healthRepositoryProvider = Provider<HealthRepository>((ref) {
  return HealthRepository(ref.watch(dioProvider));
});

final apiHealthProvider = FutureProvider.autoDispose<HealthStatus>((ref) {
  return ref.watch(healthRepositoryProvider).checkHealth();
});
