import 'dart:developer' as dev;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Shows FAYED notifications in the phone's status bar, with sound, while the
/// app is running (foreground or recently in the background).
///
/// New rows of `public.notifications` arrive through Supabase Realtime. When
/// the app is closed, FCM push (push.dart) shows them on the same channels.
class LocalAlerts {
  LocalAlerts._();
  static final instance = LocalAlerts._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  void Function(String route)? _onOpen;

  static const _soundChannel = AndroidNotificationChannel(
    'fayed_alerts',
    'حياة لغيرك',
    description: 'تحديثات الطلبات والتبرعات',
    importance: Importance.high,
    playSound: true,
  );
  static const _silentChannel = AndroidNotificationChannel(
    'fayed_alerts_silent',
    'حياة لغيرك (بدون صوت)',
    description: 'تحديثات بدون صوت',
    importance: Importance.defaultImportance,
    playSound: false,
    enableVibration: false,
  );

  static bool get supported =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  /// [onOpen] receives the in-app route stored in a tapped notification.
  Future<void> init({required void Function(String route) onOpen}) async {
    _onOpen = onOpen;
    if (!supported || _ready) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
        onDidReceiveNotificationResponse: (r) {
          final route = r.payload;
          if (route != null && route.startsWith('/')) _onOpen?.call(route);
        },
      );
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(_soundChannel);
      await android?.createNotificationChannel(_silentChannel);
      await android?.requestNotificationsPermission();
      _ready = true;

      // App opened by tapping a notification while it was closed.
      final launch = await _plugin.getNotificationAppLaunchDetails();
      final route = launch?.notificationResponse?.payload;
      if ((launch?.didNotificationLaunchApp ?? false) && route != null && route.startsWith('/')) {
        _onOpen?.call(route);
      }
    } catch (e) {
      dev.log('LocalAlerts init failed ${e.runtimeType}', name: 'fayed');
    }
  }

  Future<void> show({
    required String id,
    required String title,
    required String body,
    required String route,
    required bool sound,
  }) async {
    if (!_ready) return;
    final channel = sound ? _soundChannel : _silentChannel;
    try {
      await _plugin.show(
        // Same (tag, id) that FCM uses for a push with tag = notification id,
        // so if both arrive the second replaces the first.
        id: 0,
        title: title,
        body: body.isEmpty ? null : body,
        payload: route,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            tag: id,
            importance: channel.importance,
            priority: sound ? Priority.high : Priority.defaultPriority,
            playSound: sound,
            enableVibration: sound,
          ),
          iOS: DarwinNotificationDetails(presentAlert: true, presentSound: sound, presentBadge: true),
        ),
      );
    } catch (e) {
      dev.log('LocalAlerts show failed ${e.runtimeType}', name: 'fayed');
    }
  }
}
