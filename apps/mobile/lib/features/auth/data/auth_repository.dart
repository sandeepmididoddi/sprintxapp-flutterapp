import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/config/firebase_bootstrap.dart';
import '../../../core/network/dio_provider.dart';

class AuthUserSession {
  const AuthUserSession({
    required this.userId,
    required this.onboardingCompleted,
    required this.roles,
    this.email,
  });

  final String userId;
  final bool onboardingCompleted;
  final List<String> roles;
  final String? email;

  factory AuthUserSession.fromSessionJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? json;
    final rawRoles = user['roles'] as List<dynamic>? ?? const [];
    return AuthUserSession(
      userId: user['id'] as String? ?? '',
      onboardingCompleted: user['onboarding_completed'] as bool? ?? false,
      roles: rawRoles.map((e) => e.toString()).toList(),
      email: user['email'] as String?,
    );
  }
}

class AuthRepository {
  AuthRepository({required this._dio, required this._firebaseReady});

  final Dio _dio;
  final bool _firebaseReady;
  bool _googleInitialized = false;

  bool get isReady => _firebaseReady;

  bool get isSignedIn => _firebaseReady && _auth.currentUser != null;

  String? get currentDisplayName => _firebaseReady ? _auth.currentUser?.displayName : null;

  String? get currentEmail => _firebaseReady ? _auth.currentUser?.email : null;

  FirebaseAuth get _auth {
    if (!_firebaseReady) {
      throw StateError(
        'Firebase is not initialized on this platform. On Web, pass --dart-define=FIREBASE_WEB_APP_ID=<id>.',
      );
    }
    return FirebaseAuth.instance;
  }

  Future<AuthUserSession> _syncBackendSession(User user) async {
    final idToken = await user.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Failed to obtain Firebase ID token');
    }
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/session',
      options: Options(headers: {'Authorization': 'Bearer $idToken'}),
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('Empty /auth/session response');
    }
    return AuthUserSession.fromSessionJson(data);
  }

  Future<AuthUserSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user;
    if (user == null) throw StateError('Firebase returned no user');
    return _syncBackendSession(user);
  }

  Future<AuthUserSession> registerWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user;
    if (user == null) throw StateError('Firebase returned no user');
    if (displayName != null && displayName.trim().isNotEmpty) {
      await user.updateDisplayName(displayName.trim());
    }
    return _syncBackendSession(user);
  }

  Future<AuthUserSession> signInWithGoogle() async {
    final UserCredential cred;
    if (kIsWeb) {
      cred = await _auth.signInWithPopup(GoogleAuthProvider());
    } else {
      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize();
        _googleInitialized = true;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw StateError('Google sign-in did not return an ID token');
      }
      cred = await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
    }
    final user = cred.user;
    if (user == null) throw StateError('Google sign-in returned no user');
    return _syncBackendSession(user);
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  /// Sends an SMS OTP via Firebase Phone Auth.
  /// On Web, Firebase returns a [ConfirmationResult] (and uses reCAPTCHA).
  Future<ConfirmationResult> sendMobileOtpWeb(String phoneNumber) async {
    return _auth.signInWithPhoneNumber(phoneNumber.trim());
  }

  /// Confirms the 6-digit OTP code from [ConfirmationResult] and syncs backend session.
  Future<AuthUserSession> confirmMobileOtpWeb({
    required ConfirmationResult confirmationResult,
    required String smsCode,
  }) async {
    final cred = await confirmationResult.confirm(smsCode.trim());
    final user = cred.user;
    if (user == null) throw StateError('Phone verification returned no user');
    return _syncBackendSession(user);
  }

  /// Native Android/iOS Firebase Phone Auth flow.
  Future<void> verifyMobileOtpNative({
    required String phoneNumber,
    required void Function(String verificationId) onCodeSent,
    required void Function(FirebaseAuthException error) onFailed,
    required void Function(AuthUserSession session) onAutoVerified,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber.trim(),
      verificationCompleted: (credential) async {
        final cred = await _auth.signInWithCredential(credential);
        final user = cred.user;
        if (user != null) {
          onAutoVerified(await _syncBackendSession(user));
        }
      },
      verificationFailed: onFailed,
      codeSent: (verificationId, _) => onCodeSent(verificationId),
      codeAutoRetrievalTimeout: (_) {},
    );
  }

  /// Confirms native SMS code using the `verificationId` from [verifyMobileOtpNative].
  Future<AuthUserSession> confirmMobileOtpNative({
    required String verificationId,
    required String smsCode,
  }) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode.trim(),
    );
    final cred = await _auth.signInWithCredential(credential);
    final user = cred.user;
    if (user == null) throw StateError('Phone verification returned no user');
    return _syncBackendSession(user);
  }

  Future<AuthUserSession> completeOnboarding({
    required String firstName,
    required String lastName,
    required String username,
    required String primaryPersona,
    String? phoneNumber,
    DateTime? dateOfBirth,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Please sign in or create an account first');
    }
    final idToken = await user.getIdToken();
    final dobIso = dateOfBirth == null
        ? null
        : '${dateOfBirth.year.toString().padLeft(4, '0')}-${dateOfBirth.month.toString().padLeft(2, '0')}-${dateOfBirth.day.toString().padLeft(2, '0')}';

    final response = await _dio.post<Map<String, dynamic>>(
      '/onboarding/complete',
      data: {
        'first_name': firstName.trim(),
        'last_name': lastName.trim(),
        'username': username.trim(),
        'primary_persona': primaryPersona,
        if (phoneNumber != null && phoneNumber.trim().isNotEmpty)
          'phone_number': phoneNumber.trim(),
        'date_of_birth': ?dobIso,
      },
      options: Options(headers: {'Authorization': 'Bearer $idToken'}),
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('Empty /onboarding/complete response');
    }
    return AuthUserSession.fromSessionJson(data);
  }

  Future<void> signOut() async {
    if (_firebaseReady) {
      await _auth.signOut();
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    dio: ref.watch(dioProvider),
    firebaseReady: ref.watch(firebaseReadyProvider),
  );
});
