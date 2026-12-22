import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/design/theme.dart';
import '../core/errors/app_failure.dart';
import '../core/errors/server_messages_en.dart';
import '../domain/enums.dart';
import '../domain/risk.dart';
import '../l10n/app_localizations.dart';

/// Localized labels and semantic colors for domain values.
extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Semantic tone used by badges and banners.
enum Tone { neutral, info, success, warning, error, primary }

({Color fg, Color bg}) toneColors(BuildContext c, Tone t) {
  final k = c.colors;
  return switch (t) {
    Tone.neutral => (fg: k.textSecondary, bg: k.surfaceMuted),
    Tone.info => (fg: k.info, bg: k.infoSoft),
    Tone.success => (fg: k.success, bg: k.successSoft),
    Tone.warning => (fg: k.warning, bg: k.warningSoft),
    Tone.error => (fg: k.error, bg: k.errorSoft),
    Tone.primary => (fg: k.primary, bg: k.primarySoft),
  };
}

String roleLabel(AppLocalizations l, UserRole r) => switch (r) {
      UserRole.donor => l.roleDonor,
      UserRole.beneficiary => l.roleBeneficiary,
      UserRole.pharmacist => l.rolePharmacist,
      UserRole.doctor => l.roleDoctor,
      UserRole.charity => l.roleCharity,
      UserRole.admin => l.roleAdmin,
    };

String roleLabelFromName(AppLocalizations l, String name) {
  final r = UserRole.parse(name);
  return r == null ? name : roleLabel(l, r);
}

String requestStatusLabel(AppLocalizations l, RequestStatus s) => switch (s) {
      RequestStatus.submitted => l.statusSubmitted,
      RequestStatus.underReview => l.statusUnderReview,
      RequestStatus.needsInfo => l.statusNeedsInfo,
      RequestStatus.medicalReview => l.statusMedicalReview,
      RequestStatus.pharmacyReview => l.statusPharmacyReview,
      RequestStatus.approved => l.statusApproved,
      RequestStatus.rejected => l.statusRejected,
      RequestStatus.appealed => l.statusAppealed,
      RequestStatus.fulfilled => l.statusFulfilled,
      RequestStatus.cancelled => l.statusCancelled,
    };

Tone requestStatusTone(RequestStatus s) => switch (s) {
      RequestStatus.submitted => Tone.info,
      RequestStatus.underReview || RequestStatus.medicalReview || RequestStatus.pharmacyReview => Tone.primary,
      RequestStatus.needsInfo || RequestStatus.appealed => Tone.warning,
      RequestStatus.approved || RequestStatus.fulfilled => Tone.success,
      RequestStatus.rejected => Tone.error,
      RequestStatus.cancelled => Tone.neutral,
    };

String donationStatusLabel(AppLocalizations l, DonationStatus s) => switch (s) {
      DonationStatus.submitted => l.statusSubmitted,
      DonationStatus.underReview => l.statusUnderReview,
      DonationStatus.accepted => l.statusAccepted,
      DonationStatus.received => l.statusReceived,
      DonationStatus.available => l.statusAvailable,
      DonationStatus.dispensed => l.statusDispensed,
      DonationStatus.rejected => l.statusRejected,
      DonationStatus.withdrawn => l.statusWithdrawn,
      DonationStatus.withdrawnByFacility => l.statusWithdrawnByFacility,
    };

Tone donationStatusTone(DonationStatus s) => switch (s) {
      DonationStatus.submitted => Tone.info,
      DonationStatus.underReview || DonationStatus.accepted || DonationStatus.received => Tone.primary,
      DonationStatus.available || DonationStatus.dispensed => Tone.success,
      DonationStatus.rejected => Tone.error,
      DonationStatus.withdrawn || DonationStatus.withdrawnByFacility => Tone.neutral,
    };

/// Timeline events store raw status strings for either workflow.
String anyStatusLabel(AppLocalizations l, String raw) {
  final r = RequestStatus.values.where((s) => s.value == raw).firstOrNull;
  if (r != null) return requestStatusLabel(l, r);
  final d = DonationStatus.values.where((s) => s.value == raw).firstOrNull;
  if (d != null) return donationStatusLabel(l, d);
  return raw;
}

String dosageFormLabel(AppLocalizations l, String key) => switch (key) {
      'tablets' => l.formTablets,
      'capsules' => l.formCapsules,
      'syrup' => l.formSyrup,
      'injection' => l.formInjection,
      'cream' => l.formCream,
      'drops' => l.formDrops,
      'inhaler' => l.formInhaler,
      'other' => l.formOther,
      _ => key,
    };

String riskLabel(AppLocalizations l, RiskSignal s) => switch (s) {
      RiskSignal.duplicatePrescription => l.riskDuplicatePrescription,
      RiskSignal.manyRecentRequests => l.riskManyRequests,
      RiskSignal.missingPrescription => l.riskNoPrescription,
    };

String failureMessage(AppLocalizations l, Object error) {
  final f = AppFailure.from(error);
  return switch (f.kind) {
    FailureKind.network => l.errorNetwork,
    FailureKind.permission => l.errorPermission,
    FailureKind.rateLimited => l.errorRateLimited,
    FailureKind.invalidCredentials => l.errorAuthInvalid,
    FailureKind.tooManyAttempts => l.errorTooManyAttempts,
    FailureKind.emailInUse => l.errorEmailInUse,
    FailureKind.otpInvalid => l.errorOtpInvalid,
    FailureKind.phoneInUse => l.errorPhoneInUse,
    FailureKind.emailNotConfirmed => l.errorEmailNotConfirmed,
    FailureKind.rejected => _serverText(l, f.serverMessage) ?? l.errorGeneric,
    FailureKind.notFound || FailureKind.generic => l.errorGeneric,
  };
}

/// The database writes its messages in Arabic; in the English UI show the
/// English version when one is known (otherwise the Arabic text as is).
String? _serverText(AppLocalizations l, String? ar) {
  if (ar == null) return null;
  return l.localeName.startsWith('en') ? (serverMessageEn(ar) ?? ar) : ar;
}

String formatDate(BuildContext context, DateTime? d) {
  if (d == null) return '—';
  final locale = Localizations.localeOf(context).toLanguageTag();
  return DateFormat.yMMMd(locale).add_jm().format(d.toLocal());
}
