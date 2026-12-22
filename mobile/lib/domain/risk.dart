/// Advisory fraud/abuse signals shown to human reviewers.
///
/// These NEVER approve or reject anything on their own: they only highlight
/// things a pharmacist, doctor or admin should look at.
enum RiskSignal { duplicatePrescription, manyRecentRequests, missingPrescription }

class RiskInput {
  const RiskInput({
    required this.requiresPrescription,
    required this.prescriptionFiles,
    required this.otherRequestsWithSameHash,
    required this.requestsByUserLast30Days,
  });

  final bool requiresPrescription;
  final int prescriptionFiles;
  final int otherRequestsWithSameHash;
  final int requestsByUserLast30Days;
}

abstract final class RiskRules {
  static const manyRequestsThreshold = 4;

  static List<RiskSignal> evaluate(RiskInput i) => [
        if (i.otherRequestsWithSameHash > 0) RiskSignal.duplicatePrescription,
        if (i.requestsByUserLast30Days >= manyRequestsThreshold) RiskSignal.manyRecentRequests,
        if (i.requiresPrescription && i.prescriptionFiles == 0) RiskSignal.missingPrescription,
      ];
}
