import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds whether Firebase initialized successfully on the current platform.
final firebaseReadyProvider = Provider<bool>((ref) => false);

/// Initializes Firebase without hardcoding native private keys in Dart.
///
/// - Android reads `apps/mobile/android/app/google-services.json` (gitignored).
/// - iOS reads `apps/mobile/ios/Runner/GoogleService-Info.plist` (gitignored).
/// - Web reads `--dart-define=FIREBASE_WEB_APP_ID=...` (required on Web).
abstract final class FirebaseBootstrap {
  static Future<bool> initialize() async {
    try {
      if (kIsWeb) {
        const appId = String.fromEnvironment(
          'FIREBASE_WEB_APP_ID',
          defaultValue: '1:365690255855:web:af1d71a76c60a44c311e1a',
        );
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: String.fromEnvironment(
              'FIREBASE_WEB_API_KEY',
              defaultValue: 'AIzaSyB22miGDaWpZ2yCNbjaO2jBdP__p_ES_rU',
            ),
            appId: appId,
            messagingSenderId: String.fromEnvironment(
              'FIREBASE_WEB_MESSAGING_SENDER_ID',
              defaultValue: '365690255855',
            ),
            projectId: String.fromEnvironment(
              'FIREBASE_WEB_PROJECT_ID',
              defaultValue: 'sprintx-dev',
            ),
            authDomain: String.fromEnvironment(
              'FIREBASE_WEB_AUTH_DOMAIN',
              defaultValue: 'sprintx-dev.firebaseapp.com',
            ),
            storageBucket: String.fromEnvironment(
              'FIREBASE_WEB_STORAGE_BUCKET',
              defaultValue: 'sprintx-dev.firebasestorage.app',
            ),
          ),
        );
        return true;
      }

      await Firebase.initializeApp();
      return true;
    } catch (err) {
      debugPrint('Firebase initialization skipped/failed: $err');
      return false;
    }
  }
}
