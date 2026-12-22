import 'models.dart' show Json;

String _s(Object? v) => v == null ? '' : '$v';
int _i(Object? v) => v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);
DateTime? _d(Object? v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;

/// One encouragement badge on the "Your impact" page.
class ImpactBadge {
  const ImpactBadge({required this.code, required this.progress, required this.goal});
  final String code;
  final int progress;
  final int goal;
  bool get earned => progress >= goal;
  double get ratio => goal <= 0 ? 1 : (progress / goal).clamp(0, 1).toDouble();

  factory ImpactBadge.fromJson(Json m) =>
      ImpactBadge(code: _s(m['code']), progress: _i(m['progress']), goal: _i(m['goal']));
}

/// What a donor's donations achieved so far (public.my_impact()).
class Impact {
  const Impact({
    this.donations = 0,
    this.boxes = 0,
    this.boxesDispensed = 0,
    this.patients = 0,
    this.valueEgp = 0,
    this.boxValueEgp = 0,
    this.invites = 0,
    this.campaigns = 0,
    this.firstDonation,
    this.badges = const [],
  });
  final int donations;
  final int boxes;
  final int boxesDispensed;
  final int patients;
  final int valueEgp;
  final int boxValueEgp;
  final int invites;
  final int campaigns;
  final DateTime? firstDonation;
  final List<ImpactBadge> badges;

  factory Impact.fromJson(Json m) => Impact(
        donations: _i(m['donations']),
        boxes: _i(m['boxes']),
        boxesDispensed: _i(m['boxes_dispensed']),
        patients: _i(m['patients']),
        valueEgp: _i(m['value_egp']),
        boxValueEgp: _i(m['box_value_egp']),
        invites: _i(m['invites']),
        campaigns: _i(m['campaigns']),
        firstDonation: _d(m['first_donation']),
        badges: [
          for (final b in (m['badges'] as List? ?? const [])) ImpactBadge.fromJson(Map<String, dynamic>.from(b as Map)),
        ],
      );
}

/// "Tell me when this medicine is available".
class WaitlistEntry {
  const WaitlistEntry({
    required this.id,
    required this.medicineName,
    this.governorate = '',
    this.active = true,
    this.notifiedCount = 0,
    this.lastNotifiedAt,
    this.createdAt,
  });
  final String id;
  final String medicineName;
  final String governorate;
  final bool active;
  final int notifiedCount;
  final DateTime? lastNotifiedAt;
  final DateTime? createdAt;

  factory WaitlistEntry.fromRow(Json m) => WaitlistEntry(
        id: _s(m['id']),
        medicineName: _s(m['medicine_name']),
        governorate: _s(m['governorate']),
        active: m['active'] == true,
        notifiedCount: _i(m['notified_count']),
        lastNotifiedAt: _d(m['last_notified_at']),
        createdAt: _d(m['created_at']),
      );
}

/// Receipt of an approved request; its code is shown as a QR to the pharmacist.
class Handover {
  const Handover({required this.requestId, required this.code, this.confirmedAt});
  final String requestId;
  final String code;
  final DateTime? confirmedAt;
  bool get confirmed => confirmedAt != null;

  /// What the QR encodes; the pharmacist's scanner reads the code after the last ':'.
  String get payload => 'fayed:handover:$requestId:$code';

  /// Easier to read aloud / type: ABCD-EFGH-IJKL.
  String get displayCode => code.replaceAllMapped(RegExp(r'.{4}(?!$)'), (m) => '${m[0]}-');

  factory Handover.fromRow(Json m) =>
      Handover(requestId: _s(m['request_id']), code: _s(m['code']), confirmedAt: _d(m['confirmed_at']));
}

class HandoverResult {
  const HandoverResult({required this.ok, this.error = '', this.requestId = '', this.medicineName = '', this.quantity = 0});
  final bool ok;
  final String error;
  final String requestId;
  final String medicineName;
  final int quantity;

  factory HandoverResult.fromJson(Json m) => HandoverResult(
        ok: m['ok'] == true,
        error: _s(m['error']),
        requestId: _s(m['request_id']),
        medicineName: _s(m['medicine_name']),
        quantity: _i(m['quantity']),
      );
}

enum CampaignStatus { pending, active, ended, rejected }

class Campaign {
  const Campaign({
    required this.id,
    required this.title,
    this.description = '',
    this.keywords = const [],
    this.targetBoxes = 1,
    this.governorate = '',
    this.facilityName = '',
    this.startsOn,
    this.endsOn,
    this.status = CampaignStatus.active,
    this.rejectionReason = '',
    this.boxesCollected = 0,
    this.boxesPledged = 0,
    this.donors = 0,
    this.mine = false,
  });
  final String id;
  final String title;
  final String description;
  final List<String> keywords;
  final int targetBoxes;
  final String governorate;
  final String facilityName;
  final DateTime? startsOn;
  final DateTime? endsOn;
  final CampaignStatus status;
  final String rejectionReason;
  final int boxesCollected;
  final int boxesPledged;
  final int donors;
  final bool mine;

  double get progress => targetBoxes <= 0 ? 0 : (boxesCollected / targetBoxes).clamp(0, 1).toDouble();
  int get daysLeft {
    final e = endsOn;
    if (e == null) return 0;
    final today = DateTime.now();
    return DateTime(e.year, e.month, e.day).difference(DateTime(today.year, today.month, today.day)).inDays;
  }

  bool get running => status == CampaignStatus.active && daysLeft >= 0;

  factory Campaign.fromRow(Json m) => Campaign(
        id: _s(m['id']),
        title: _s(m['title']),
        description: _s(m['description']),
        keywords: [for (final k in (m['keywords'] as List? ?? const [])) '$k'],
        targetBoxes: _i(m['target_boxes']),
        governorate: _s(m['governorate']),
        facilityName: _s(m['facility_name']),
        startsOn: DateTime.tryParse(_s(m['starts_on'])),
        endsOn: DateTime.tryParse(_s(m['ends_on'])),
        status: CampaignStatus.values.firstWhere((s) => s.name == m['status'], orElse: () => CampaignStatus.pending),
        rejectionReason: _s(m['rejection_reason']),
        boxesCollected: _i(m['boxes_collected']),
        boxesPledged: _i(m['boxes_pledged']),
        donors: _i(m['donors']),
        mine: m['mine'] == true,
      );
}

/// A medicine kept at home; the app reminds the user to donate it early.
class ExpiryReminder {
  const ExpiryReminder({
    required this.id,
    required this.medicineName,
    required this.expiryYear,
    required this.expiryMonth,
    this.quantity = 1,
    this.remindMonths = 4,
    this.remindedAt,
  });
  final String id;
  final String medicineName;
  final int expiryYear;
  final int expiryMonth;
  final int quantity;
  final int remindMonths;
  final DateTime? remindedAt;

  /// Whole months from this month until the expiry month (negative = expired).
  int get monthsLeft {
    final now = DateTime.now();
    return (expiryYear * 12 + expiryMonth) - (now.year * 12 + now.month);
  }

  bool get due => monthsLeft <= remindMonths;
  bool get expired => monthsLeft < 0;

  /// Same rule as private.expiry_ok: the expiry month is at least 2 months after this one.
  bool get stillDonatable => monthsLeft >= 2;

  factory ExpiryReminder.fromRow(Json m) => ExpiryReminder(
        id: _s(m['id']),
        medicineName: _s(m['medicine_name']),
        expiryYear: _i(m['expiry_year']),
        expiryMonth: _i(m['expiry_month']),
        quantity: _i(m['quantity']),
        remindMonths: _i(m['remind_months']),
        remindedAt: _d(m['reminded_at']),
      );
}

/// A box in a facility's stock that will expire soon.
class ExpiringItem {
  const ExpiringItem({
    required this.donationId,
    required this.medicineName,
    this.strength = '',
    this.dosageForm = '',
    this.quantity = 0,
    this.expiryYear = 0,
    this.expiryMonth = 0,
    this.monthsLeft = 0,
    this.status = '',
    this.facilityName = '',
    this.governorate = '',
    this.openRequests = 0,
  });
  final String donationId;
  final String medicineName;
  final String strength;
  final String dosageForm;
  final int quantity;
  final int expiryYear;
  final int expiryMonth;
  final int monthsLeft;
  final String status;
  final String facilityName;
  final String governorate;
  final int openRequests;

  factory ExpiringItem.fromRow(Json m) => ExpiringItem(
        donationId: _s(m['donation_id']),
        medicineName: _s(m['medicine_name']),
        strength: _s(m['strength']),
        dosageForm: _s(m['dosage_form']),
        quantity: _i(m['quantity']),
        expiryYear: _i(m['expiry_year']),
        expiryMonth: _i(m['expiry_month']),
        monthsLeft: _i(m['months_left']),
        status: _s(m['status']),
        facilityName: _s(m['facility_name']),
        governorate: _s(m['governorate']),
        openRequests: _i(m['open_requests']),
      );
}
