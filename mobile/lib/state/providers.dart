import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/notifications/local_alerts.dart';
import '../core/notifications/push.dart';
import '../data/content_models.dart';
import '../data/models.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/content_repository.dart';
import '../data/repositories/donation_repository.dart';
import '../data/repositories/engagement_repository.dart';
import '../data/repositories/request_repository.dart';
import '../data/repositories/storage_repository.dart';
import '../data/repositories/user_repository.dart';

// ------------------------------------------------------------------ Supabase
final supabaseProvider = Provider<SupabaseClient>((_) => Supabase.instance.client);

// -------------------------------------------------------------- repositories
final authRepoProvider = Provider((ref) => AuthRepository(ref.watch(supabaseProvider).auth));
final storageRepoProvider = Provider((ref) {
  final db = ref.watch(supabaseProvider);
  return StorageRepository(
    db.storage,
    // The server skips the owner's own files and de-duplicates for 10 min.
    onPrivateRead: (kind, refId) async {
      final uid = db.auth.currentUser?.id;
      if (uid == null) return;
      await db.rpc('log_document_access', params: {'p_kind': kind, 'p_ref': refId});
    },
  );
});
final userRepoProvider = Provider((ref) => UserRepository(ref.watch(supabaseProvider)));
final facilityRepoProvider = Provider((ref) => FacilityRepository(ref.watch(supabaseProvider)));
final settingsRepoProvider = Provider((ref) => SettingsRepository(ref.watch(supabaseProvider)));
final notificationRepoProvider = Provider((ref) => NotificationRepository(ref.watch(supabaseProvider)));
final reportRepoProvider = Provider((ref) => ReportRepository(ref.watch(supabaseProvider)));
final catalogRepoProvider = Provider((ref) => CatalogRepository(ref.watch(supabaseProvider)));
final adminRepoProvider = Provider((ref) => AdminRepository(ref.watch(supabaseProvider)));
final donationRepoProvider = Provider(
  (ref) => DonationRepository(ref.watch(supabaseProvider), ref.watch(storageRepoProvider)),
);
final requestRepoProvider = Provider(
  (ref) => RequestRepository(ref.watch(supabaseProvider), ref.watch(storageRepoProvider)),
);
final contentRepoProvider = Provider((ref) => ContentRepository(ref.watch(supabaseProvider)));
final feedbackRepoProvider = Provider((ref) => FeedbackRepository(ref.watch(supabaseProvider)));
final banRepoProvider = Provider((ref) => BanRepository(ref.watch(supabaseProvider)));
final avatarRepoProvider = Provider((ref) => AvatarRepository(ref.watch(supabaseProvider)));
final engagementRepoProvider = Provider((ref) => EngagementRepository(ref.watch(supabaseProvider)));

// --------------------------------------------------- public content (no login)
final pageProvider = StreamProvider.autoDispose.family<AppPage?, String>(
  (ref, slug) => ref.watch(contentRepoProvider).page(slug),
);
final helpItemsProvider = StreamProvider.autoDispose.family<List<HelpItem>, String>(
  (ref, kind) => ref.watch(contentRepoProvider).help(kind),
);
final contactInfoProvider = StreamProvider.autoDispose<ContactInfo>((ref) => ref.watch(contentRepoProvider).contact());

/// Profile photo bytes for (uid, version); version 0 means no photo.
final avatarBytesProvider = FutureProvider.family<Uint8List?, (String, int)>((ref, key) async {
  if (key.$2 <= 0) return null;
  return ref.watch(avatarRepoProvider).read(key.$1);
});

// --------------------------------------------------------------- session
final authStateProvider = StreamProvider<User?>((ref) => ref.watch(authRepoProvider).authChanges());

/// The signed-in user's id; changes only on sign-in / sign-out, so profile
/// listeners are not rebuilt on every token refresh.
final currentUidProvider = Provider<String?>((ref) => ref.watch(authStateProvider.select((a) => a.value?.id)));

/// The signed-in user's profile (null when signed out, or until the
/// one-time onboarding step has chosen a role).
final currentUserProvider = StreamProvider<AppUser?>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(null);
  return ref.watch(userRepoProvider).watch(uid).map((u) => (u == null || !u.onboarded) ? null : u);
});

/// Phone number verified via OTP on the account (E.164), or null.
final verifiedPhoneProvider = Provider<String?>((ref) => verifiedPhoneOf(ref.watch(authStateProvider).value));

final platformSettingsProvider = StreamProvider<PlatformSettings>((ref) {
  if (ref.watch(currentUidProvider) == null) return Stream.value(const PlatformSettings());
  return ref.watch(settingsRepoProvider).watch();
});

final myNotificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(notificationRepoProvider).mine(uid);
});

final unreadCountProvider = Provider<int>(
  (ref) => ref.watch(myNotificationsProvider).value?.where((n) => !n.read).length ?? 0,
);

// ------------------------------------------------------------ connectivity
final onlineProvider = StreamProvider<bool>((ref) async* {
  final c = Connectivity();
  bool online(List<ConnectivityResult> r) => r.any((x) => x != ConnectivityResult.none);
  yield online(await c.checkConnectivity());
  yield* c.onConnectivityChanged.map(online);
});

// ------------------------------------------------------- local preferences
final sharedPrefsProvider = Provider<SharedPreferences>(
  (_) => throw UnimplementedError('overridden in main()'),
);

class AppPrefs {
  const AppPrefs({
    required this.themeMode,
    required this.locale,
    required this.onboardingSeen,
    this.notificationSound = true,
    this.textScale = 1.0,
  });
  final ThemeMode themeMode;
  final Locale locale;
  final bool onboardingSeen;

  /// Play a sound with new notifications (device setting).
  final bool notificationSound;

  /// Extra text size for easier reading (1.0 normal, up to 1.3), when the
  /// admin allows it.
  final double textScale;

  static const textScales = [1.0, 1.15, 1.3];

  AppPrefs copyWith({
    ThemeMode? themeMode,
    Locale? locale,
    bool? onboardingSeen,
    bool? notificationSound,
    double? textScale,
  }) =>
      AppPrefs(
        themeMode: themeMode ?? this.themeMode,
        locale: locale ?? this.locale,
        onboardingSeen: onboardingSeen ?? this.onboardingSeen,
        notificationSound: notificationSound ?? this.notificationSound,
        textScale: textScale ?? this.textScale,
      );
}

class AppPrefsNotifier extends Notifier<AppPrefs> {
  static const _kTheme = 'theme_mode';
  static const _kLocale = 'locale';
  static const _kOnboarding = 'onboarding_seen';
  static const _kSound = 'notification_sound';
  static const _kTextScale = 'text_scale';

  SharedPreferences get _p => ref.read(sharedPrefsProvider);

  @override
  AppPrefs build() => AppPrefs(
        themeMode: ThemeMode.values.firstWhere(
          (m) => m.name == _p.getString(_kTheme),
          orElse: () => ThemeMode.system,
        ),
        locale: Locale(_p.getString(_kLocale) ?? 'ar'),
        onboardingSeen: _p.getBool(_kOnboarding) ?? false,
        notificationSound: _p.getBool(_kSound) ?? true,
        textScale: AppPrefs.textScales.contains(_p.getDouble(_kTextScale)) ? _p.getDouble(_kTextScale)! : 1.0,
      );

  Future<void> setTextScale(double v) async {
    state = state.copyWith(textScale: v);
    await _p.setDouble(_kTextScale, v);
  }

  Future<void> setNotificationSound(bool on) async {
    state = state.copyWith(notificationSound: on);
    await _p.setBool(_kSound, on);
    // Mirror it on the profile so push (sent by the server) uses the same choice.
    final user = ref.read(currentUserProvider).value;
    if (user != null) {
      await ref.read(userRepoProvider).setNotificationPref(user.id, {...user.notificationPrefs, 'sound': on})
          .catchError((Object _) {});
    }
  }

  Future<void> setTheme(ThemeMode m) async {
    state = state.copyWith(themeMode: m);
    await _p.setString(_kTheme, m.name);
  }

  Future<void> setLocale(Locale l) async {
    state = state.copyWith(locale: l);
    await _p.setString(_kLocale, l.languageCode);
  }

  Future<void> completeOnboarding() async {
    state = state.copyWith(onboardingSeen: true);
    await _p.setBool(_kOnboarding, true);
  }
}

final appPrefsProvider = NotifierProvider<AppPrefsNotifier, AppPrefs>(AppPrefsNotifier.new);

// ---------------------------------------------------- notification alerts
/// In-app route a notification opens.
String? notificationRoute(AppNotification n, bool staff) => switch (n.refType) {
      'request' when n.refId.isNotEmpty => staff ? '/review/request/${n.refId}' : '/requests/${n.refId}',
      'donation' when n.refId.isNotEmpty => staff ? '/review/donation/${n.refId}' : '/donations/${n.refId}',
      'feedback' => '/feedback',
      _ => switch (n.type) {
          'availability_waitlist' when n.refId.isNotEmpty => '/catalog/${n.refId}',
          'donation_reminder' => '/reminders',
          'invite_joined' => '/impact',
          'donation_dispensed' => '/impact',
          'campaign_status' || 'campaign_new' => '/campaigns',
          _ => null,
        },
    };

/// Settings switch (profiles.notification_prefs key) that controls a
/// notification type, or null when it is always delivered (account status,
/// verification…). Keep in sync with supabase/functions/send-push/index.ts.
String? notificationPrefKey(String type) {
  const admin = {'ban_request', 'campaign_new', 'deletion_request', 'doctor_needed', 'feedback_new', 'request_appeal', 'risk_flag'};
  if (admin.contains(type)) return 'admin';
  if (type.startsWith('request_')) return 'requestUpdates';
  if (type.startsWith('donation_')) return 'donationUpdates';
  if (type.startsWith('availability')) return 'availability';
  return null;
}

/// Whether a notification's body may appear on the lock screen / status bar.
/// Bodies of request, donation and availability notifications name medicines
/// or carry a medical reason, so the system alert shows only the title and the
/// details stay inside the app. Keep in sync with send-push/index.ts.
bool notificationBodyIsPrivate(String type, String? refType) =>
    refType == 'request' ||
    refType == 'donation' ||
    type.startsWith('request_') ||
    type.startsWith('donation_') ||
    type.startsWith('availability') ||
    type == 'risk_flag';

/// Watches the signed-in user's notifications and shows each new unread one
/// in the status bar, with sound unless the user turned it off. The first
/// load only records what is already there, so old items never ring.
final notificationAlertsProvider = Provider<void>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return;
  final seen = <String>{};
  var primed = false;
  ref.listen<AsyncValue<List<AppNotification>>>(myNotificationsProvider, (_, next) {
    final list = next.value;
    if (list == null) return;
    if (!primed) {
      seen.addAll(list.map((n) => n.id));
      primed = true;
      return;
    }
    final user = ref.read(currentUserProvider).value;
    final role = user?.role;
    final staff = role != null && (role.isStaff || role.name == 'admin');
    final sound = ref.read(appPrefsProvider).notificationSound;
    // With push on, the system shows alerts while the app is in the
    // background; showing them here too would ring twice.
    final background = Push.instance.active &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed;
    for (final n in list.reversed) {
      if (!seen.add(n.id) || n.read || background) continue;
      final key = notificationPrefKey(n.type);
      if (key != null && user?.notificationPrefs[key] == false) continue;
      LocalAlerts.instance.show(
        id: n.id,
        title: n.title,
        body: notificationBodyIsPrivate(n.type, n.refType) ? '' : n.body,
        route: notificationRoute(n, staff) ?? '/notifications',
        sound: sound,
      );
    }
  }, fireImmediately: true);
});
