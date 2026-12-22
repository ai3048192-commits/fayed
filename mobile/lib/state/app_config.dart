import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/repositories/base.dart';
import 'providers.dart';

/// Settings the admin controls from the web dashboard (public.app_config,
/// one row, readable before sign-in). Changes arrive live via Realtime.
class AppConfig {
  const AppConfig({
    this.appNameAr = 'حياة لغيرك',
    this.appNameEn = 'Life for Others',
    this.androidUrl = '',
    this.iosUrl = '',
    this.shareMessageAr = '',
    this.shareMessageEn = '',
    this.latestVersion = '',
    this.minVersion = '',
    this.forceUpdate = false,
    this.updateMessageAr = '',
    this.updateMessageEn = '',
    this.maintenanceMode = false,
    this.maintenanceMessageAr = '',
    this.maintenanceMessageEn = '',
    this.registrationEnabled = true,
    this.donationsEnabled = true,
    this.requestsEnabled = true,
    this.announcementEnabled = false,
    this.announcementTone = 'info',
    this.announcementAr = '',
    this.announcementEn = '',
    this.announcementUrl = '',
    this.darkModeEnabled = true,
    this.largeTextEnabled = true,
    this.loaded = false,
  });

  final String appNameAr;
  final String appNameEn;
  final String androidUrl;
  final String iosUrl;
  final String shareMessageAr;
  final String shareMessageEn;
  final String latestVersion;
  final String minVersion;
  final bool forceUpdate;
  final String updateMessageAr;
  final String updateMessageEn;
  final bool maintenanceMode;
  final String maintenanceMessageAr;
  final String maintenanceMessageEn;
  final bool registrationEnabled;
  final bool donationsEnabled;
  final bool requestsEnabled;
  final bool announcementEnabled;
  final String announcementTone;
  final String announcementAr;
  final String announcementEn;
  final String announcementUrl;

  /// The admin decides whether users may pick dark mode / larger text.
  final bool darkModeEnabled;
  final bool largeTextEnabled;

  /// False for the built-in defaults used until the row is read.
  final bool loaded;

  static String _s(Object? v) => v == null ? '' : '$v';
  static bool _b(Object? v, bool d) => v is bool ? v : d;

  factory AppConfig.fromRow(Json m) => AppConfig(
        appNameAr: _s(m['app_name_ar']).isEmpty ? 'حياة لغيرك' : _s(m['app_name_ar']),
        appNameEn: _s(m['app_name_en']).isEmpty ? 'Life for Others' : _s(m['app_name_en']),
        androidUrl: _s(m['android_url']),
        iosUrl: _s(m['ios_url']),
        shareMessageAr: _s(m['share_message_ar']),
        shareMessageEn: _s(m['share_message_en']),
        latestVersion: _s(m['latest_version']),
        minVersion: _s(m['min_version']),
        forceUpdate: _b(m['force_update'], false),
        updateMessageAr: _s(m['update_message_ar']),
        updateMessageEn: _s(m['update_message_en']),
        maintenanceMode: _b(m['maintenance_mode'], false),
        maintenanceMessageAr: _s(m['maintenance_message_ar']),
        maintenanceMessageEn: _s(m['maintenance_message_en']),
        registrationEnabled: _b(m['registration_enabled'], true),
        donationsEnabled: _b(m['donations_enabled'], true),
        requestsEnabled: _b(m['requests_enabled'], true),
        announcementEnabled: _b(m['announcement_enabled'], false),
        announcementTone: _s(m['announcement_tone']).isEmpty ? 'info' : _s(m['announcement_tone']),
        announcementAr: _s(m['announcement_ar']),
        announcementEn: _s(m['announcement_en']),
        announcementUrl: _s(m['announcement_url']),
        darkModeEnabled: _b(m['dark_mode_enabled'], true),
        largeTextEnabled: _b(m['large_text_enabled'], true),
        loaded: true,
      );

  String pick(String lang, String ar, String en) => lang == 'en' ? (en.isNotEmpty ? en : ar) : (ar.isNotEmpty ? ar : en);
  String appName(String lang) => pick(lang, appNameAr, appNameEn);
  String shareMessage(String lang) => pick(lang, shareMessageAr, shareMessageEn);
  String updateMessage(String lang) => pick(lang, updateMessageAr, updateMessageEn);
  String maintenanceMessage(String lang) => pick(lang, maintenanceMessageAr, maintenanceMessageEn);
  String announcement(String lang) => pick(lang, announcementAr, announcementEn);

  /// Store page for this device, or ''.
  String storeUrl(bool ios) => ios ? (iosUrl.isNotEmpty ? iosUrl : androidUrl) : (androidUrl.isNotEmpty ? androidUrl : iosUrl);

  /// [current] is older than the minimum allowed version: the app must update.
  bool mustUpdate(String current) =>
      minVersion.isNotEmpty && compareVersions(current, minVersion) < 0 ||
      forceUpdate && latestVersion.isNotEmpty && compareVersions(current, latestVersion) < 0;

  /// A newer version exists but this one still works.
  bool canUpdate(String current) => latestVersion.isNotEmpty && compareVersions(current, latestVersion) < 0;
}

/// Compares dotted versions numerically ("1.10.0" > "1.9.3"); returns -1, 0 or 1.
int compareVersions(String a, String b) {
  List<int> parts(String v) => v.split(RegExp(r'[.+]')).map((p) => int.tryParse(p) ?? 0).toList();
  final x = parts(a), y = parts(b);
  for (var i = 0; i < 4; i++) {
    final p = i < x.length ? x[i] : 0, q = i < y.length ? y[i] : 0;
    if (p != q) return p < q ? -1 : 1;
  }
  return 0;
}

class AppConfigRepository with SupabaseGuards {
  AppConfigRepository(this.db);
  @override
  final SupabaseClient db;

  Stream<AppConfig> watch() => live('app_config', () async {
        final row = await db.from('app_config').select().maybeSingle();
        return row == null ? const AppConfig(loaded: true) : AppConfig.fromRow(row);
      });
}

final appConfigRepoProvider = Provider((ref) => AppConfigRepository(ref.watch(supabaseProvider)));

final appConfigStreamProvider = StreamProvider<AppConfig>((ref) => ref.watch(appConfigRepoProvider).watch());

/// The admin's settings; built-in defaults until loaded (or when offline),
/// so the app never blocks on this row.
final appConfigProvider = Provider<AppConfig>((ref) => ref.watch(appConfigStreamProvider).value ?? const AppConfig());
