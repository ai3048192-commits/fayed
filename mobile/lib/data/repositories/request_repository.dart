import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../domain/enums.dart';
import '../../domain/risk.dart';
import '../../domain/validators.dart';
import '../models.dart';
import '../stock_models.dart';
import 'base.dart';
import 'storage_repository.dart';

class RequestDraft {
  RequestDraft({
    required this.medicineName,
    required this.dosageForm,
    required this.quantity,
    required this.governorate,
    required this.facilityId,
    required this.requiresPrescription,
    required this.prescriptions,
    required this.contactName,
    required this.address,
    this.activeIngredient = '',
    this.strength = '',
    this.notes = '',
    this.catalogItemId = '',
    this.forSomeoneElse = false,
    this.patientName = '',
    this.relation = '',
  });

  final String medicineName;
  final String activeIngredient;
  final String strength;
  final String dosageForm;
  final int quantity;
  final String notes;
  final String governorate;
  final String facilityId;
  final String catalogItemId;
  final bool forSomeoneElse;
  final bool requiresPrescription;
  final List<UploadFile> prescriptions;
  final String contactName;
  final String address;
  final String patientName;
  final String relation;
}

class RequestRepository with SupabaseGuards {
  RequestRepository(this.db, this.storage);
  @override
  final SupabaseClient db;
  final StorageRepository storage;

  static String prescriptionPath(MedRequest r, int i) => 'prescriptions/${r.beneficiaryId}/${r.id}/$i';

  // ------------------------------------------------------------ beneficiary
  /// Uploads prescriptions, then creates the request through the RPC. The
  /// server adds the private contact (with the verified phone from the
  /// account, never from the app), the first timeline event, the rate-limit
  /// stamp, fraud flags and the facility notification in one transaction.
  Future<String> submit({required String uid, required String verifiedPhone, required RequestDraft d}) =>
      guard(() async {
        final id = const Uuid().v4();
        if (d.prescriptions.isNotEmpty) {
          await storage.uploadAll('prescriptions/$uid/$id', d.prescriptions);
        }
        await rpc('create_request', {
          'p_id': id,
          'p_medicine_name': Validators.clean(d.medicineName),
          'p_active_ingredient': _opt(d.activeIngredient),
          'p_strength': _opt(d.strength),
          'p_dosage_form': d.dosageForm,
          'p_quantity': d.quantity,
          'p_notes': _opt(d.notes),
          'p_governorate': d.governorate,
          'p_facility_id': d.facilityId,
          'p_catalog_item_id': d.catalogItemId.isEmpty ? null : d.catalogItemId,
          'p_for_someone_else': d.forSomeoneElse,
          'p_requires_prescription': d.requiresPrescription,
          'p_prescription_files': d.prescriptions.length,
          'p_prescription_hashes': d.prescriptions.map((p) => p.sha256Hex).toList(),
          'p_contact_full_name': Validators.clean(d.contactName),
          'p_contact_address': _opt(d.address),
          'p_patient_name': d.forSomeoneElse ? _opt(d.patientName) : null,
          'p_relation': d.forSomeoneElse ? _opt(d.relation) : null,
        });
        return id;
      });

  Stream<List<MedRequest>> mine(String uid) => _list(
        (q) => q.eq('beneficiary_id', uid).order('created_at', ascending: false).limit(100),
        filter: ('beneficiary_id', uid),
      );

  Future<void> cancel(String id) => rpc('cancel_request', {'p_id': id});

  Future<void> respondToInfo({
    required MedRequest r,
    required String response,
    required List<UploadFile> newFiles,
  }) =>
      guard(() async {
        if (newFiles.isNotEmpty) {
          await storage.uploadAll('prescriptions/${r.beneficiaryId}/${r.id}', newFiles);
        }
        // Without new files the existing ones (and their fingerprints) stay.
        await rpc('answer_request_info', {
          'p_id': r.id,
          'p_response': Validators.clean(response),
          'p_prescription_files': newFiles.isNotEmpty ? newFiles.length : r.prescriptionFiles,
          'p_prescription_hashes':
              newFiles.isNotEmpty ? newFiles.map((p) => p.sha256Hex).toList() : r.prescriptionHashes,
        });
      });

  Future<void> appeal(String id, String reason) =>
      rpc('appeal_request', {'p_id': id, 'p_reason': Validators.clean(reason)});

  // ------------------------------------------------------------------ shared
  Stream<MedRequest?> watch(String id) => live(
        'requests',
        () async {
          final row = await db.from('requests').select().eq('id', id).maybeSingle();
          return row == null ? null : MedRequest.fromRow(row);
        },
        filter: ('id', id),
      );

  /// Contact details: readable by the owner, the facility's pharmacist and
  /// admins only (never doctors) — enforced by RLS.
  Stream<RequestContact?> contact(String id) => live(
        'request_contacts',
        () async {
          final row = await db.from('request_contacts').select().eq('request_id', id).maybeSingle();
          return row == null ? null : RequestContact.fromMap(row);
        },
        filter: ('request_id', id),
      );

  Stream<List<TimelineEvent>> events(String id) => live(
        'request_events',
        () async {
          final rows = await db.from('request_events').select().eq('request_id', id).order('created_at').limit(100);
          return rows.map(TimelineEvent.fromRow).toList();
        },
        filter: ('request_id', id),
      );

  // ------------------------------------------------------------------- staff
  Stream<List<MedRequest>> forFacility(String facilityId) => _list(
        (q) => q.eq('facility_id', facilityId).order('updated_at', ascending: false).limit(200),
        filter: ('facility_id', facilityId),
      );

  Stream<List<MedRequest>> forDoctor(String uid) => _list(
        (q) => q.eq('assigned_doctor_id', uid).order('updated_at', ascending: false).limit(200),
        filter: ('assigned_doctor_id', uid),
      );

  Stream<List<MedRequest>> byStatus(RequestStatus status) => _list(
        (q) => q.eq('status', status.value).order('updated_at', ascending: false).limit(100),
      );

  Stream<List<MedRequest>> _list(
    PostgrestTransformBuilder<Rows> Function(PostgrestFilterBuilder<Rows> q) build, {
    (String, String)? filter,
  }) =>
      live('requests', () async {
        final rows = await build(db.from('requests').select());
        return rows.map(MedRequest.fromRow).toList();
      }, filter: filter);

  Stream<List<ReviewNote>> notes(String id) => live(
        'request_notes',
        () async {
          final rows = await db.from('request_notes').select().eq('request_id', id).order('created_at').limit(200);
          return rows.map(ReviewNote.fromRow).toList();
        },
        filter: ('request_id', id),
      );

  /// The author and role are set by the server from the session.
  Future<void> addNote({required String requestId, required String uid, required UserRole role, required String text}) =>
      guard(() => db.from('request_notes').insert({'request_id': requestId, 'body': Validators.clean(text)}));

  /// Staff/admin status change. The server checks the role and the allowed
  /// transition, then writes the audit entry, the timeline event and the
  /// beneficiary notification in the same transaction.
  Future<void> transition({
    required MedRequest request,
    required RequestStatus to,
    String? reason,
    String? infoRequest,
    List<String>? riskFlags,
  }) =>
      rpc('staff_transition_request', {
        'p_id': request.id,
        'p_to': to.value,
        'p_reason': _opt(reason ?? ''),
        'p_info_request': _opt(infoRequest ?? ''),
        'p_risk_flags': riskFlags,
      });

  /// Admin: assign a verified doctor (status unchanged).
  Future<void> assignDoctor({required MedRequest request, required String doctorId, String? reason}) =>
      rpc('admin_assign_request', {
        'p_id': request.id,
        'p_doctor_id': doctorId,
        'p_facility_id': null,
        'p_reason': _opt(reason ?? '') ?? 'إسناد طبيب للمراجعة الطبية',
      });

  /// Staff: stock that may serve this request, with reasons and differences.
  Future<StockMatch> matchStock(String requestId) => guard(() async {
        final r = await rpc('staff_match_candidates', {'p_request': requestId, 'p_limit': 20});
        return StockMatch.fromJson(Map<String, dynamic>.from(r as Map));
      });

  /// Pharmacist / charity staff: the facility's stock box by box
  /// (view: available | incoming | expiring | all). Needs migration 20261222400000.
  Future<Map<String, dynamic>> facilityInventory({String view = 'available'}) => guard(() async {
        final r = await rpc('staff_inventory', {'p_facility': null, 'p_view': view});
        return Map<String, dynamic>.from(r as Map);
      });

  /// Pharmacist / charity staff: the facility's activity over [days] days.
  Future<Map<String, dynamic>> facilityReport({int days = 30}) => guard(() async {
        final r = await rpc('staff_facility_report', {'p_facility': null, 'p_days': days});
        return Map<String, dynamic>.from(r as Map);
      });

  /// Pharmacist / admin: reserve boxes atomically. A substitute (not the same
  /// medicine, strength and form) needs the pharmacist's written reason.
  Future<void> reserveStock({
    required String requestId,
    required String donationId,
    required int quantity,
    String? substitutionNote,
  }) =>
      rpc('staff_reserve_stock', {
        'p_request': requestId,
        'p_donation': donationId,
        'p_quantity': quantity,
        'p_substitution_note': _opt(substitutionNote ?? ''),
      });

  Future<void> releaseStock({required String requestId, required String reason}) =>
      rpc('staff_release_reservation', {'p_request': requestId, 'p_reason': Validators.clean(reason)});

  /// Advisory risk signals for reviewers. Duplicate prescriptions across ALL
  /// facilities are detected by the server at submission (risk_flags); the
  /// recent-requests count is scoped to what this reviewer may read.
  Future<List<RiskSignal>> riskSignals(MedRequest r, {required UserRole role, required String facilityId}) async {
    final dupes = r.riskFlags
        .where((f) => f == 'duplicate_prescription_other_account' || f == 'prescription_reused')
        .length;
    var recent = 0;
    if (role != UserRole.doctor) {
      try {
        final since = DateTime.now().toUtc().subtract(const Duration(days: 30)).toIso8601String();
        final res = await db
            .from('requests')
            .select('id')
            .eq('beneficiary_id', r.beneficiaryId)
            .gte('created_at', since)
            .count(CountOption.exact);
        recent = res.count;
      } catch (_) {
        // Signals are best-effort; never block the review.
      }
    }
    return RiskRules.evaluate(RiskInput(
      requiresPrescription: r.requiresPrescription,
      prescriptionFiles: r.prescriptionFiles,
      otherRequestsWithSameHash: dupes,
      requestsByUserLast30Days: recent,
    ));
  }
}

String? _opt(String v) {
  final c = Validators.clean(v);
  return c.isEmpty ? null : c;
}

/// Admin-only operations (mobile "lite" view). The full dashboard is web.
class AdminRepository with SupabaseGuards {
  AdminRepository(this.db);
  @override
  final SupabaseClient db;

  Stream<List<AppUser>> pendingAccounts() => live('profiles', () async {
        final rows = await db
            .from('profiles')
            .select()
            .eq('account_status', 'pending')
            .order('created_at', ascending: false)
            .limit(100);
        return rows.map(AppUser.fromRow).toList();
      });

  /// Active doctors with a verified license (the only ones assignable).
  Stream<List<AppUser>> activeDoctors() => live('profiles', () async {
        final rows = await db
            .from('profiles')
            .select('*, professionals!inner(verified)')
            .eq('role', 'doctor')
            .eq('account_status', 'active')
            .eq('professionals.verified', true)
            .limit(200);
        return rows.map(AppUser.fromRow).toList();
      });

  Future<void> setAccountStatus({
    required String adminId,
    required AppUser target,
    required AccountStatus status,
    String? facilityId,
    String? reason,
  }) =>
      rpc('admin_set_user', {
        'p_user_id': target.id,
        'p_role': target.role.name,
        'p_status': status.name,
        'p_facility_id': (target.role == UserRole.pharmacist || target.role == UserRole.charity)
            ? (facilityId ?? (target.facilityId.isEmpty ? null : target.facilityId))
            : null,
        'p_reason': _opt(reason ?? '') ?? 'مراجعة المدير',
      });

  Future<Map<String, int>> counts() => guard(() async {
        final s = Map<String, dynamic>.from(await rpc('admin_stats') as Map);
        int n(String k) => (s[k] as num?)?.toInt() ?? 0;
        return {'users': n('users'), 'openRequests': n('open_requests'), 'donations': n('donations_pending')};
      });
}
