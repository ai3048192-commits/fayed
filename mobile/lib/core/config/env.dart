/// Build-time configuration, injected with `--dart-define-from-file=env/<name>.json`.
///
/// Only the project URL and the public (anon / publishable) key live here.
/// They are safe to ship in the app: every table is protected by Row Level
/// Security. The service_role key and the database password must NEVER be
/// put in the app.
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured =>
      supabaseUrl.startsWith('https://') && supabaseAnonKey.isNotEmpty && supabaseAnonKey != 'replace-me';

  // Firebase is used ONLY for push (FCM). Values come from the Firebase
  // console › Project settings › Your apps (they are public identifiers, not
  // secrets). Leave them empty and the app runs without push notifications.
  static const firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const firebaseProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const firebaseSenderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const firebaseAndroidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  static const firebaseIosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const firebaseIosBundleId = String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID');
}
