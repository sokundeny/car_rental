import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase settings from the `.env` file, which is not stored in git:
///
///     flutter run -d chrome --dart-define-from-file=.env
///
/// Without that option these are all empty and the app runs in demo mode.
abstract final class FirebaseEnv {
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const _bucket = String.fromEnvironment('FIREBASE_STORAGE_BUCKET');

  static const isConfigured = _projectId != '';

  static FirebaseOptions get options {
    if (kIsWeb) return _web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => _android,
      TargetPlatform.iOS => _ios,
      _ => throw UnsupportedError(
        'Firebase is set up for web, Android and iOS.',
      ),
    };
  }

  static const _web = FirebaseOptions(
    apiKey: String.fromEnvironment('FIREBASE_WEB_API_KEY'),
    appId: String.fromEnvironment('FIREBASE_WEB_APP_ID'),
    authDomain: String.fromEnvironment('FIREBASE_AUTH_DOMAIN'),
    projectId: _projectId,
    messagingSenderId: _senderId,
    storageBucket: _bucket,
  );

  static const _android = FirebaseOptions(
    apiKey: String.fromEnvironment('FIREBASE_ANDROID_API_KEY'),
    appId: String.fromEnvironment('FIREBASE_ANDROID_APP_ID'),
    projectId: _projectId,
    messagingSenderId: _senderId,
    storageBucket: _bucket,
  );

  static const _ios = FirebaseOptions(
    apiKey: String.fromEnvironment('FIREBASE_IOS_API_KEY'),
    appId: String.fromEnvironment('FIREBASE_IOS_APP_ID'),
    iosClientId: String.fromEnvironment('FIREBASE_IOS_CLIENT_ID'),
    iosBundleId: String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID'),
    projectId: _projectId,
    messagingSenderId: _senderId,
    storageBucket: _bucket,
  );
}
