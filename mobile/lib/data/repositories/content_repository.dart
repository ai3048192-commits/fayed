import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_failure.dart';
import '../../domain/validators.dart';
import '../content_models.dart';
import 'base.dart';
import 'storage_repository.dart';

/// Pages, FAQ, app guide, contact details and facility locations. Everyone
/// can read them (also before sign-in); only admins change them, through RPCs.
class ContentRepository with SupabaseGuards {
  ContentRepository(this.db);
  @override
  final SupabaseClient db;

  Stream<AppPage?> page(String slug) => live(
        'app_pages',
        () async {
          final row = await db.from('app_pages').select().eq('slug', slug).maybeSingle();
          return row == null ? null : AppPage.fromRow(row);
        },
        filter: ('slug', slug),
      );

  Stream<List<AppPage>> pages() => live('app_pages', () async {
        final rows = await db.from('app_pages').select();
        final list = rows.map(AppPage.fromRow).toList();
        list.sort((a, b) => AppPage.slugs.indexOf(a.slug).compareTo(AppPage.slugs.indexOf(b.slug)));
        return list;
      });

  /// [kind] is `faq` or `guide`. Admins also receive unpublished items.
  Stream<List<HelpItem>> help(String kind) => live(
        'help_items',
        () async {
          final rows = await db.from('help_items').select().eq('kind', kind).order('sort_order').order('created_at');
          return rows.map(HelpItem.fromRow).toList();
        },
        filter: ('kind', kind),
      );

  Stream<ContactInfo> contact() => live('contact_info', () async {
        final row = await db.from('contact_info').select().maybeSingle();
        return ContactInfo.fromRow(row);
      });

  Future<List<FacilityLocation>> locations({String? governorate}) => guard(() async {
        final rows = await db.rpc('facility_locations', params: {'p_governorate': governorate}) as List;
        return rows.map((r) => FacilityLocation.fromRow(Map<String, dynamic>.from(r as Map))).toList();
      });

  // ------------------------------------------------------------------ admin
  Future<void> savePage(AppPage p) => rpc('admin_save_page', {
        'p_slug': p.slug,
        'p_title_ar': Validators.clean(p.titleAr),
        'p_body_ar': p.bodyAr.trim(),
        'p_title_en': Validators.clean(p.titleEn),
        'p_body_en': p.bodyEn.trim(),
      });

  Future<void> saveHelpItem(HelpItem h) => rpc('admin_save_help_item', {
        'p_id': h.id.isEmpty ? null : h.id,
        'p_kind': h.kind,
        'p_title_ar': Validators.clean(h.titleAr),
        'p_body_ar': h.bodyAr.trim(),
        'p_title_en': Validators.clean(h.titleEn),
        'p_body_en': h.bodyEn.trim(),
        'p_sort_order': h.sortOrder,
        'p_published': h.published,
      });

  Future<void> deleteHelpItem(String id) => rpc('admin_delete_help_item', {'p_id': id});

  Future<void> saveContact(ContactInfo c) => rpc('admin_save_contact_info', {
        'p_email': c.email.trim(),
        'p_phone': c.phone.trim(),
        'p_whatsapp': c.whatsapp.trim(),
        'p_address_ar': c.addressAr.trim(),
        'p_address_en': c.addressEn.trim(),
        'p_working_hours_ar': c.hoursAr.trim(),
        'p_working_hours_en': c.hoursEn.trim(),
        'p_website': c.website.trim(),
        'p_facebook': c.facebook.trim(),
      });

  /// Admin, or the facility's owner.
  Future<void> setFacilityLocation(String id, {double? lat, double? lng, String hours = ''}) =>
      rpc('set_facility_location', {
        'p_id': id,
        'p_latitude': lat,
        'p_longitude': lng,
        'p_working_hours': hours.trim(),
      });
}

/// Complaints and suggestions.
class FeedbackRepository with SupabaseGuards {
  FeedbackRepository(this.db);
  @override
  final SupabaseClient db;

  Stream<List<FeedbackItem>> mine(String uid) => live(
        'feedback',
        () async {
          final rows = await db.from('feedback').select().eq('user_id', uid).order('created_at', ascending: false).limit(50);
          return rows.map(FeedbackItem.fromRow).toList();
        },
        filter: ('user_id', uid),
      );

  Future<void> submit(FeedbackKind kind, String subject, String message) => rpc('submit_feedback', {
        'p_kind': kind.name,
        'p_subject': Validators.clean(subject),
        'p_message': message.trim(),
      });

  /// Admin: every message, newest first, optionally one status only.
  Stream<List<FeedbackItem>> all({FeedbackStatus? status}) => live('feedback', () async {
        var q = db.from('feedback').select();
        if (status != null) q = q.eq('status', status.db);
        final rows = await q.order('created_at', ascending: false).limit(200);
        return rows.map(FeedbackItem.fromRow).toList();
      });

  Future<void> reply(String id, FeedbackStatus status, String reply) => rpc('admin_reply_feedback', {
        'p_id': id,
        'p_status': status.db,
        'p_reply': reply.trim().isEmpty ? null : reply.trim(),
      });
}

/// Ban requests (doctor/pharmacist → admin) and the banned-email list.
class BanRepository with SupabaseGuards {
  BanRepository(this.db);
  @override
  final SupabaseClient db;

  /// Anyone (also signed out) may ask; the database trigger is the real guard.
  Future<bool> isEmailBanned(String email) async {
    try {
      return await db.rpc('is_email_banned', params: {'p_email': email.trim()}) == true;
    } catch (_) {
      return false;
    }
  }

  /// Staff: ask the admin to ban the user behind a request or a donation.
  Future<void> requestBan({required String refType, required String refId, required String reason}) =>
      rpc('staff_request_ban', {'p_ref_type': refType, 'p_ref_id': refId, 'p_reason': reason.trim()});

  Future<List<BanRequest>> requests({String? status = 'pending'}) => guard(() async {
        final rows = await db.rpc('admin_ban_requests', params: {'p_status': status}) as List;
        return rows.map((r) => BanRequest.fromRow(Map<String, dynamic>.from(r as Map))).toList();
      });

  Future<List<BannedEmail>> banned() => guard(() async {
        final rows = await db.from('banned_emails').select().order('created_at', ascending: false).limit(500);
        return rows.map(BannedEmail.fromRow).toList();
      });

  Future<void> decide(String id, {required bool approve, String note = ''}) => rpc('admin_decide_ban', {
        'p_id': id,
        'p_approve': approve,
        'p_note': note.trim().isEmpty ? null : note.trim(),
      });

  Future<void> banUser(String userId, String reason) =>
      rpc('admin_ban_user', {'p_user_id': userId, 'p_reason': reason.trim()});

  Future<void> unban(String email, String reason) =>
      rpc('admin_unban_email', {'p_email': email, 'p_reason': reason.trim()});

  Future<List<AdminUserRow>> searchUsers(String query) => guard(() async {
        final rows = await db.rpc('admin_search_users', params: {'p_query': query.trim()}) as List;
        return rows.map((r) => AdminUserRow.fromRow(Map<String, dynamic>.from(r as Map))).toList();
      });
}

/// Profile photo at `avatars/<uid>/avatar` (private bucket).
class AvatarRepository with SupabaseGuards {
  AvatarRepository(this.db);
  @override
  final SupabaseClient db;

  static const maxBytes = 2 * 1024 * 1024;

  Future<void> upload(String uid, UploadFile file, int currentVersion) => guard(() async {
        if (file.bytes.lengthInBytes >= maxBytes) throw const AppFailure(FailureKind.rejected, 'avatar/too-large');
        await db.storage.from('avatars').uploadBinary(
              '$uid/avatar',
              file.bytes,
              fileOptions: FileOptions(contentType: file.contentType, upsert: true, cacheControl: '0'),
            );
        await db.from('profiles').update({'avatar_version': currentVersion + 1}).eq('id', uid);
      });

  Future<void> remove(String uid) => guard(() async {
        await db.storage.from('avatars').remove(['$uid/avatar']);
        await db.from('profiles').update({'avatar_version': 0}).eq('id', uid);
      });

  Future<Uint8List?> read(String uid) async {
    try {
      return await db.storage.from('avatars').download('$uid/avatar');
    } catch (_) {
      return null;
    }
  }
}
