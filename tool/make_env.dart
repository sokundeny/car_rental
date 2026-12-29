import 'dart:io';

/// Writes `.env` from the file that `flutterfire configure` creates:
///
///     dart run tool/make_env.dart
void main() {
  final source = File('lib/firebase_options.dart');
  if (!source.existsSync()) {
    stderr.writeln('Run "flutterfire configure" first.');
    exit(1);
  }
  final text = source.readAsStringSync();

  String value(String platform, String field) {
    final block = RegExp(
      'FirebaseOptions $platform = FirebaseOptions\\((.*?)\\);',
      dotAll: true,
    ).firstMatch(text)?.group(1);
    return RegExp("$field:\\s*'([^']*)'").firstMatch(block ?? '')?.group(1) ??
        '';
  }

  // Shared by all platforms, so use the first one that was configured.
  String shared(String field) => ['web', 'android', 'ios']
      .map((p) => value(p, field))
      .firstWhere((v) => v.isNotEmpty, orElse: () => '');

  final env = {
    'FIREBASE_PROJECT_ID': shared('projectId'),
    'FIREBASE_SENDER_ID': shared('messagingSenderId'),
    'FIREBASE_STORAGE_BUCKET': shared('storageBucket'),
    'FIREBASE_AUTH_DOMAIN': value('web', 'authDomain'),
    'FIREBASE_WEB_API_KEY': value('web', 'apiKey'),
    'FIREBASE_WEB_APP_ID': value('web', 'appId'),
    'FIREBASE_ANDROID_API_KEY': value('android', 'apiKey'),
    'FIREBASE_ANDROID_APP_ID': value('android', 'appId'),
    'FIREBASE_IOS_API_KEY': value('ios', 'apiKey'),
    'FIREBASE_IOS_APP_ID': value('ios', 'appId'),
    'FIREBASE_IOS_CLIENT_ID': value('ios', 'iosClientId'),
    'FIREBASE_IOS_BUNDLE_ID': value('ios', 'iosBundleId'),
  };
  File(
    '.env',
  ).writeAsStringSync(env.entries.map((e) => '${e.key}=${e.value}\n').join());
  stdout.writeln('Wrote .env for ${env['FIREBASE_PROJECT_ID']}.');
}
