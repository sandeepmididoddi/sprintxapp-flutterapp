import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Returns Dio `Options` containing the active Firebase ID token (`Authorization: Bearer ...`)
/// when running outside widget tests and signed in via Firebase. Returns `null` safely otherwise.
Future<Options?> getFirebaseAuthOptions() async {
  final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
  if (isTest) return null;
  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) return null;
    return Options(headers: {'Authorization': 'Bearer $token'});
  } catch (_) {
    return null;
  }
}
