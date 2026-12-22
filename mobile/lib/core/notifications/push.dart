import 'dart:async';
import 'dart:developer' as dev;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env.dart';

/// Push notifications through Firebase Cloud Messaging, so alerts reach the
/// phone while the app is closed.
///
/// Flow: a row in `public.notifications` → Database Webhook → Edge Function
/// `send-push` (supabase/functions/send-push) → FCM → this device. The device
/// token is saved with `register_device_token` after sign-in and removed on
/// sign-out. While the app is open, LocalAlerts (Realtime) shows the alert
/// instead; FCM does not draw notifications for a foreground app.
class Push {
  Push._();
  static final instance = Push._();

  bool _ready = false;
  String? _token;
  String? _uid;
  StreamSubscription<String>? _refresh;

  /// True once Firebase is configured and initialised on this device.
  bool get active => _ready;

  static FirebaseOptions? get _options {
    if (kIsWeb || Env.firebaseApiKey.isEmpty || Env.firebaseProjectId.isEmpty || Env.firebaseSenderId.isEmpty) {
      return null;
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.android when Env.firebaseAndroidAppId.isNotEmpty => const FirebaseOptions(
          apiKey: Env.firebaseApiKey,
          appId: Env.firebaseAndroidAppId,
          messagingSenderId: Env.firebaseSenderId,
          projectId: Env.firebaseProjectId,
        ),
      TargetPlatform.iOS when Env.firebaseIosAppId.isNotEmpty => FirebaseOptions(
          apiKey: Env.firebaseApiKey,
          appId: Env.firebaseIosAppId,
          messagingSenderId: Env.firebaseSenderId,
          projectId: Env.firebaseProjectId,
          iosBundleId: Env.firebaseIosBundleId.isEmpty ? null : Env.firebaseIosBundleId,
        ),
      _ => null,
    };
  }

  /// Call once at start-up. [onOpen] receives the in-app route of a tapped push.
  Future<void> init({required void Function(String route) onOpen}) async {
    final options = _options;
    if (options == null || _ready) return;
    try {
      await Firebase.initializeApp(options: options);
      _ready = true;

      void open(RemoteMessage m) {
        final route = m.data['route'];
        if (route is String && route.startsWith('/')) onOpen(route);
      }

      FirebaseMessaging.onMessageOpenedApp.listen(open);
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) open(initial);
    } catch (e) {
      dev.log('Push init failed ${e.runtimeType}', name: 'fayed');
    }
  }

  /// Links this device to [uid] (or unlinks it when [uid] is null).
  Future<void> setUser(String? uid) async {
    if (!_ready || uid == _uid) return;
    _uid = uid;
    if (uid == null) {
      await _refresh?.cancel();
      _refresh = null;
      return;
    }
    try {
      final messaging = FirebaseMessaging.instance;
      // Android 13+ asks via LocalAlerts; this covers iOS.
      await messaging.requestPermission();
      // FCM registration tokens (sent to as `message.token` by send-push).
      // The newer register()/onRegistered FID flow is not used yet.
      // ignore: deprecated_member_use
      _token = await messaging.getToken();
      await _save(_token);
      await _refresh?.cancel();
      // ignore: deprecated_member_use
      _refresh = messaging.onTokenRefresh.listen((t) {
        _token = t;
        _save(t);
      });
    } catch (e) {
      dev.log('Push register failed ${e.runtimeType}', name: 'fayed');
    }
  }

  Future<void> _save(String? token) async {
    if (token == null || _uid == null) return;
    final platform = defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
    try {
      await Supabase.instance.client.rpc('register_device_token', params: {'p_token': token, 'p_platform': platform});
    } catch (e) {
      dev.log('Push save failed ${e.runtimeType}', name: 'fayed');
    }
  }

  /// Call BEFORE signing out, while the session can still delete its own row,
  /// so the next person on this phone does not get the previous user's alerts.
  Future<void> unregister() async {
    final token = _token;
    if (!_ready || token == null) return;
    try {
      await Supabase.instance.client.from('device_tokens').delete().eq('token', token);
    } catch (e) {
      dev.log('Push unregister failed ${e.runtimeType}', name: 'fayed');
    }
  }
}
