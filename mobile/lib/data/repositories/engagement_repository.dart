import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/validators.dart';
import '../engagement_models.dart';
import 'base.dart';

/// Impact, invites, medicine waitlist, QR handover receipts, campaigns,
/// expiry reminders and expiring stock. Every write is an RPC.
class EngagementRepository with SupabaseGuards {
  EngagementRepository(this.db);
  @override
  final SupabaseClient db;

  // ---------------------------------------------------------------- impact
  Future<Impact> impact() => guard(() async {
        final r = await db.rpc('my_impact');
        return Impact.fromJson(Map<String, dynamic>.from(r as Map));
      });

  Future<String> inviteCode() => guard(() async => '${await db.rpc('my_invite_code')}');

  Future<void> redeemInvite(String code) => rpc('redeem_invite', {'p_code': code.trim()});

  // -------------------------------------------------------------- waitlist
  Stream<List<WaitlistEntry>> waitlist(String uid) => live(
        'medicine_waitlist',
        () async {
          final rows = await db.from('medicine_waitlist').select().eq('user_id', uid).eq('active', true)
              .order('created_at', ascending: false);
          return rows.map(WaitlistEntry.fromRow).toList();
        },
        filter: ('user_id', uid),
      );

  Future<void> joinWaitlist(String medicine, {String? governorate}) => rpc('join_waitlist', {
        'p_medicine_name': Validators.clean(medicine),
        'p_governorate': (governorate == null || governorate.isEmpty) ? null : governorate,
      });

  Future<void> leaveWaitlist(String id) => rpc('leave_waitlist', {'p_id': id});

  // -------------------------------------------------------------- handover
  /// The beneficiary's receipt for an approved request (null until approved).
  Stream<Handover?> handover(String requestId) => live(
        'request_handovers',
        () async {
          final row = await db.from('request_handovers').select().eq('request_id', requestId).maybeSingle();
          return row == null ? null : Handover.fromRow(row);
        },
        filter: ('request_id', requestId),
      );

  Future<HandoverResult> confirmHandover(String scanned) => guard(() async {
        final r = await db.rpc('confirm_handover', params: {'p_code': scanned.trim().replaceAll('-', '')});
        return HandoverResult.fromJson(Map<String, dynamic>.from(r as Map));
      });

  // ------------------------------------------------------------- campaigns
  Future<List<Campaign>> campaigns({bool all = false}) => guard(() async {
        final rows = await db.rpc('campaigns_list', params: {'p_all': all}) as List;
        return rows.map((r) => Campaign.fromRow(Map<String, dynamic>.from(r as Map))).toList();
      });

  Future<String> saveCampaign({
    String? id,
    required String title,
    required String description,
    required List<String> keywords,
    required int targetBoxes,
    String? governorate,
    required DateTime startsOn,
    required DateTime endsOn,
  }) =>
      guard(() async {
        String d(DateTime x) => '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-'
            '${x.day.toString().padLeft(2, '0')}';
        final r = await db.rpc('save_campaign', params: {
          'p_id': id,
          'p_title': Validators.clean(title),
          'p_description': description.trim(),
          'p_keywords': keywords,
          'p_target_boxes': targetBoxes,
          'p_governorate': (governorate == null || governorate.isEmpty) ? null : governorate,
          'p_starts_on': d(startsOn),
          'p_ends_on': d(endsOn),
        });
        return '$r';
      });

  Future<void> setCampaignStatus(String id, CampaignStatus s, {String? reason}) =>
      rpc('admin_set_campaign_status', {'p_id': id, 'p_status': s.name, 'p_reason': reason});

  Future<void> linkDonationToCampaign(String donationId, String? campaignId) =>
      rpc('link_donation_campaign', {'p_donation': donationId, 'p_campaign': campaignId});

  // ------------------------------------------------------ expiry reminders
  Stream<List<ExpiryReminder>> reminders(String uid) => live(
        'expiry_reminders',
        () async {
          final rows = await db.from('expiry_reminders').select().eq('user_id', uid)
              .order('expiry_year').order('expiry_month');
          return rows.map(ExpiryReminder.fromRow).toList();
        },
        filter: ('user_id', uid),
      );

  Future<void> saveReminder({
    String? id,
    required String medicine,
    required int quantity,
    required int year,
    required int month,
    required int remindMonths,
  }) =>
      rpc('save_expiry_reminder', {
        'p_id': id,
        'p_medicine_name': Validators.clean(medicine),
        'p_quantity': quantity,
        'p_expiry_year': year,
        'p_expiry_month': month,
        'p_remind_months': remindMonths,
      });

  Future<void> deleteReminder(String id) => rpc('delete_expiry_reminder', {'p_id': id});

  /// Sends any reminder that is due now (the server sends each one once).
  Future<void> runDueReminders() async {
    try {
      await db.rpc('run_my_expiry_reminders');
    } catch (_) {
      // best effort: the scheduled job sends them too
    }
  }

  // ------------------------------------------------------- expiring stock
  Future<List<ExpiringItem>> expiringStock({int months = 3}) => guard(() async {
        final rows = await db.rpc('expiring_stock', params: {'p_months': months}) as List;
        return rows.map((r) => ExpiringItem.fromRow(Map<String, dynamic>.from(r as Map))).toList();
      });
}
