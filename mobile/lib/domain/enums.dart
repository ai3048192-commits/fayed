/// Roles. Values are the strings stored in Firestore (users/{uid}.role).
enum UserRole {
  donor,
  beneficiary,
  pharmacist,
  doctor,
  charity,
  admin;

  static UserRole? parse(String? v) => UserRole.values.where((r) => r.name == v).firstOrNull;

  bool get isIndividual => this == donor || this == beneficiary;
  bool get isStaff => this == pharmacist || this == doctor || this == charity;
  bool get isProfessional => isStaff;
}

enum AccountStatus {
  active,
  pending,
  suspended,
  rejected;

  static AccountStatus parse(String? v) =>
      AccountStatus.values.where((s) => s.name == v).firstOrNull ?? AccountStatus.pending;
}

/// Medicine request lifecycle (requests/{id}.status).
enum RequestStatus {
  submitted('submitted'),
  underReview('under_review'),
  needsInfo('needs_info'),
  medicalReview('medical_review'),
  pharmacyReview('pharmacy_review'),
  approved('approved'),
  rejected('rejected'),
  appealed('appealed'),
  fulfilled('fulfilled'),
  cancelled('cancelled');

  const RequestStatus(this.value);
  final String value;

  static RequestStatus parse(String? v) =>
      RequestStatus.values.where((s) => s.value == v).firstOrNull ?? RequestStatus.submitted;

  bool get isOpen => !{approved, rejected, fulfilled, cancelled}.contains(this);
  bool get isFinal => {fulfilled, cancelled}.contains(this);
}

/// Donation lifecycle (donations/{id}.status).
enum DonationStatus {
  submitted('submitted'),
  underReview('under_review'),
  accepted('accepted'),
  received('received'),
  available('available'),
  dispensed('dispensed'),
  rejected('rejected'),
  withdrawn('withdrawn'),
  withdrawnByFacility('withdrawn_by_facility');

  const DonationStatus(this.value);
  final String value;

  static DonationStatus parse(String? v) =>
      DonationStatus.values.where((s) => s.value == v).firstOrNull ?? DonationStatus.submitted;

  bool get isOpen => {submitted, underReview, accepted, received}.contains(this);
}

enum DosageForm { tablets, capsules, syrup, injection, cream, drops, inhaler, other }

enum FacilityType { pharmacy, charity }
