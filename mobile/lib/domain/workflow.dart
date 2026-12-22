import 'enums.dart';

/// Client-side mirror of the state machine enforced in `firestore.rules`.
///
/// The UI uses it only to decide which actions to *offer*; the authoritative
/// check is on the server. Keep the two in sync — `test/workflow_test.dart`
/// pins the expected transitions.
abstract final class Workflow {
  static Set<RequestStatus> requestTargets(
    UserRole role,
    RequestStatus from, {
    required bool dispensingEnabled,
  }) {
    Set<RequestStatus> forRole(UserRole r) => switch ((r, from)) {
          (UserRole.pharmacist, RequestStatus.submitted) => {RequestStatus.underReview},
          (UserRole.pharmacist, RequestStatus.underReview) => {
              RequestStatus.needsInfo,
              RequestStatus.medicalReview,
              RequestStatus.approved,
              RequestStatus.rejected,
            },
          (UserRole.pharmacist, RequestStatus.pharmacyReview) => {
              RequestStatus.approved,
              RequestStatus.rejected,
              RequestStatus.needsInfo,
            },
          (UserRole.pharmacist, RequestStatus.approved) =>
            dispensingEnabled ? {RequestStatus.fulfilled} : <RequestStatus>{},
          (UserRole.charity, RequestStatus.submitted) => {RequestStatus.underReview},
          (UserRole.charity, RequestStatus.underReview) => {
              RequestStatus.needsInfo,
              RequestStatus.medicalReview,
            },
          (UserRole.doctor, RequestStatus.medicalReview) => {
              RequestStatus.pharmacyReview,
              RequestStatus.needsInfo,
              RequestStatus.rejected,
            },
          _ => <RequestStatus>{},
        };

    if (role == UserRole.admin) {
      return {
        ...forRole(UserRole.pharmacist),
        ...forRole(UserRole.doctor),
        if (from == RequestStatus.appealed) ...{RequestStatus.underReview, RequestStatus.rejected},
      };
    }
    return forRole(role);
  }

  static Set<DonationStatus> donationTargets(
    UserRole role,
    DonationStatus from, {
    required bool dispensingEnabled,
  }) {
    // Only the receiving pharmacist handles donations in the app: they hold
    // the medicine physically and publish the catalog listing.
    if (role != UserRole.pharmacist) return {};
    return switch (from) {
      DonationStatus.submitted => {DonationStatus.underReview, DonationStatus.rejected},
      DonationStatus.underReview => {DonationStatus.accepted, DonationStatus.rejected},
      DonationStatus.accepted => {DonationStatus.received, DonationStatus.rejected},
      DonationStatus.received => {DonationStatus.available, DonationStatus.rejected},
      DonationStatus.available => {
          DonationStatus.withdrawnByFacility,
          if (dispensingEnabled) DonationStatus.dispensed,
        },
      _ => {},
    };
  }

  /// Statuses requiring a written reason.
  static bool requestNeedsReason(RequestStatus to) => to == RequestStatus.rejected;
  static bool requestNeedsInfoText(RequestStatus to) => to == RequestStatus.needsInfo;
}
