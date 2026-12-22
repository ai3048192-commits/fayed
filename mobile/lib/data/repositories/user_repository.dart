import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/enums.dart';
import '../../domain/validators.dart';
import '../models.dart';
import 'base.dart';

class UserRepository with SupabaseGuards {
  UserRepository(this.db);
  @override
  final SupabaseClient db;

  Stream<AppUser?> watch(String uid) => live(
        'profiles',
        () async {
          final row = await db.from('profiles').select().eq('id', uid).maybeSingle();
          return row == null ? null : AppUser.fromRow(row);
        },
        filter: ('id', uid),
      );

  /// One-time onboarding step: name, role and governorate. The server makes
  /// professional roles `pending` and refuses `admin` or a second call.
  Future<void> createProfile({
    required String uid,
    required String displayName,
    required UserRole role,
    required String governorate,
    required String locale,
  }) =>
      rpc('complete_profile', {
        'p_display_name': Validators.clean(displayName),
        'p_role': role.name,
        'p_governorate': governorate,
        'p_locale': locale,
      });

  Future<void> updateSelf(String uid, {String? displayName, String? governorate, String? locale}) =>
      guard(() => db.from('profiles').update({
            if (displayName != null) 'display_name': Validators.clean(displayName),
            'governorate': ?governorate,
            'locale': ?locale,
          }).eq('id', uid));

  Future<void> setNotificationPref(String uid, Map<String, bool> prefs) =>
      guard(() => db.from('profiles').update({'notification_prefs': prefs}).eq('id', uid));

  /// Individuals may switch between donor and beneficiary.
  Future<void> switchIndividualRole(String uid, UserRole to) {
    assert(to.isIndividual);
    return rpc('switch_my_role', {'p_role': to.name});
  }

  /// Records a deletion request; an admin completes it (Play Store
  /// requirement: in-app path to request account and data deletion).
  Future<void> requestDeletion(String uid) => rpc('request_account_deletion');

  // ---------------------------------------------------- professional profile
  Stream<ProfessionalProfile?> watchProfessional(String uid) => live(
        'professionals',
        () async {
          final row = await db.from('professionals').select().eq('user_id', uid).maybeSingle();
          return row == null ? null : ProfessionalProfile.fromMap(row);
        },
        filter: ('user_id', uid),
      );

  Future<void> saveProfessional(String uid, ProfessionalProfile p, {required bool isNew}) => guard(() async {
        String? opt(String v) => Validators.clean(v).isEmpty ? null : Validators.clean(v);
        final data = <String, dynamic>{
          'full_name': Validators.clean(p.fullName),
          'specialty': Validators.clean(p.specialty),
          'license_number': Validators.clean(p.licenseNumber),
          'workplace': Validators.clean(p.workplace),
          'years_experience': p.yearsExperience,
          'bio': opt(p.bio),
          'links': opt(p.links),
          'license_files': p.licenseFiles,
        };
        if (isNew) {
          await db.from('professionals').insert({...data, 'user_id': uid});
        } else {
          await db.from('professionals').update(data).eq('user_id', uid);
        }
      });
}

class FacilityRepository with SupabaseGuards {
  FacilityRepository(this.db);
  @override
  final SupabaseClient db;

  Stream<List<Facility>> approved({String? governorate}) => live('facilities', () async {
        var q = db.from('facilities').select().eq('status', 'approved');
        if (governorate != null && governorate.isNotEmpty) q = q.eq('governorate', governorate);
        final rows = await q.order('name').limit(100);
        return rows.map(Facility.fromRow).toList();
      });

  /// Facilities awaiting admin approval (admin only).
  Stream<List<Facility>> pending() => live('facilities', () async {
        final rows = await db.from('facilities').select().eq('status', 'pending').order('created_at').limit(100);
        return rows.map(Facility.fromRow).toList();
      });

  /// Admin approval / suspension; the server writes the audit entry and
  /// notifies the owner in the same transaction.
  Future<void> setStatus({required String adminId, required Facility f, required String status, String? reason}) =>
      rpc('admin_set_facility_status', {
        'p_id': f.id,
        'p_status': status,
        'p_reason': _reason(reason, 'مراجعة المدير'),
      });

  /// Facilities the user registered (any status).
  Stream<List<Facility>> mine(String uid) => live(
        'facilities',
        () async {
          final rows = await db.from('facilities').select().eq('owner_id', uid).order('created_at');
          return rows.map(Facility.fromRow).toList();
        },
        filter: ('owner_id', uid),
      );

  Future<Facility?> get(String id) => guard(() async {
        if (id.isEmpty) return null;
        final row = await db.from('facilities').select().eq('id', id).maybeSingle();
        return row == null ? null : Facility.fromRow(row);
      });

  Future<void> register({
    required String ownerId,
    required String name,
    required FacilityType type,
    required String governorate,
    required String address,
    String phone = '',
    String licenseNumber = '',
  }) =>
      guard(() => db.from('facilities').insert({
            'name': Validators.clean(name),
            'type': type.name,
            'governorate': governorate,
            'address': Validators.clean(address),
            'phone': Validators.clean(phone).isEmpty ? null : Validators.clean(phone),
            'license_number': Validators.clean(licenseNumber).isEmpty ? null : Validators.clean(licenseNumber),
          }));
}

/// The RPCs require a 3+ character reason for every admin action.
String _reason(String? r, String fallback) {
  final v = Validators.clean(r ?? '');
  return v.length >= 3 ? v : fallback;
}

class SettingsRepository with SupabaseGuards {
  SettingsRepository(this.db);
  @override
  final SupabaseClient db;

  Stream<PlatformSettings> watch() => live('platform_settings', () async {
        final row = await db.from('platform_settings').select().maybeSingle();
        return PlatformSettings.fromMap(row);
      }).handleError((_) {});
}

class NotificationRepository with SupabaseGuards {
  NotificationRepository(this.db);
  @override
  final SupabaseClient db;

  Stream<List<AppNotification>> mine(String uid) => live(
        'notifications',
        () async {
          final rows = await db
              .from('notifications')
              .select()
              .eq('user_id', uid)
              .order('created_at', ascending: false)
              .limit(100);
          return rows.map(AppNotification.fromRow).toList();
        },
        filter: ('user_id', uid),
      );

  Future<void> markRead(String id) => guard(() => db.from('notifications').update({'read': true}).eq('id', id));

  Future<void> markAllRead(List<AppNotification> items) => rpc('mark_all_notifications_read');
}

class ReportRepository with SupabaseGuards {
  ReportRepository(this.db);
  @override
  final SupabaseClient db;

  Future<void> submit({
    required String reporterId,
    required String targetType,
    String targetId = '',
    required String reason,
    required String details,
  }) =>
      guard(() => db.from('reports').insert({
            'target_type': targetType,
            'target_id': targetId,
            'reason': Validators.clean(reason),
            'details': Validators.clean(details),
          }));
}
