// Stock matching and reservations (staff_match_candidates / staff_reserve_stock).
// The server only suggests; nothing is substituted automatically.

int _i(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
String _s(Object? v) => v == null ? '' : '$v';
List<String> _list(Object? v) => v is List ? v.map((e) => '$e').toList() : const [];

/// One available donation that may serve a request.
class StockCandidate {
  const StockCandidate({
    required this.donationId,
    required this.medicineName,
    required this.activeIngredient,
    required this.strength,
    required this.dosageForm,
    required this.expiryYear,
    required this.expiryMonth,
    required this.freeQuantity,
    required this.suggestedQuantity,
    required this.facilityName,
    required this.sameFacility,
    required this.exact,
    required this.reasons,
    required this.differences,
  });

  final String donationId;
  final String medicineName;
  final String activeIngredient;
  final String strength;
  final String dosageForm;
  final int expiryYear;
  final int expiryMonth;
  final int freeQuantity;
  final int suggestedQuantity;
  final String facilityName;
  final bool sameFacility;

  /// Same medicine, strength and dosage form. Anything else is a substitute
  /// that only the facility's pharmacist may approve, with a written reason.
  final bool exact;
  final List<String> reasons;
  final List<String> differences;

  factory StockCandidate.fromJson(Map<String, dynamic> m) => StockCandidate(
        donationId: _s(m['donation_id']),
        medicineName: _s(m['medicine_name']),
        activeIngredient: _s(m['active_ingredient']),
        strength: _s(m['strength']),
        dosageForm: _s(m['dosage_form']),
        expiryYear: _i(m['expiry_year']),
        expiryMonth: _i(m['expiry_month']),
        freeQuantity: _i(m['free_quantity']),
        suggestedQuantity: _i(m['suggested_quantity']),
        facilityName: _s(m['facility_name']),
        sameFacility: m['same_facility'] == true,
        exact: m['match_kind'] == 'exact',
        reasons: _list(m['reasons']),
        differences: _list(m['differences']),
      );
}

/// The live reservation of a request, if any.
class StockReservation {
  const StockReservation({
    required this.quantity,
    required this.exact,
    required this.substitutionNote,
    required this.medicineName,
    required this.strength,
    required this.dosageForm,
    required this.expiryYear,
    required this.expiryMonth,
  });

  final int quantity;
  final bool exact;
  final String substitutionNote;
  final String medicineName;
  final String strength;
  final String dosageForm;
  final int expiryYear;
  final int expiryMonth;

  factory StockReservation.fromJson(Map<String, dynamic> m) => StockReservation(
        quantity: _i(m['quantity']),
        exact: m['match_kind'] == 'exact',
        substitutionNote: _s(m['substitution_note']),
        medicineName: _s(m['medicine_name']),
        strength: _s(m['strength']),
        dosageForm: _s(m['dosage_form']),
        expiryYear: _i(m['expiry_year']),
        expiryMonth: _i(m['expiry_month']),
      );
}

class StockMatch {
  const StockMatch({
    required this.requestQuantity,
    required this.reservation,
    required this.canReserve,
    required this.canApproveSubstitute,
    required this.candidates,
  });

  final int requestQuantity;
  final StockReservation? reservation;
  final bool canReserve;
  final bool canApproveSubstitute;
  final List<StockCandidate> candidates;

  factory StockMatch.fromJson(Map<String, dynamic> m) {
    final res = m['reservation'];
    final req = m['request'];
    return StockMatch(
      requestQuantity: req is Map ? _i(req['quantity']) : 0,
      reservation: res is Map ? StockReservation.fromJson(Map<String, dynamic>.from(res)) : null,
      canReserve: m['can_reserve'] == true,
      canApproveSubstitute: m['can_approve_substitute'] == true,
      candidates: (m['candidates'] is List ? m['candidates'] as List : const [])
          .whereType<Map>()
          .map((e) => StockCandidate.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
