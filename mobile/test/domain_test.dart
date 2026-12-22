import 'package:fayed/domain/enums.dart';
import 'package:fayed/domain/risk.dart';
import 'package:fayed/domain/validators.dart';
import 'package:fayed/domain/workflow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators', () {
    test('email', () {
      expect(Validators.isEmail('user@example.com'), isTrue);
      expect(Validators.isEmail(' user@example.com '), isTrue);
      expect(Validators.isEmail('user@'), isFalse);
      expect(Validators.isEmail('a b@example.com'), isFalse);
    });

    test('password policy: length and common passwords', () {
      expect(Validators.passwordTooShort('short'), isTrue);
      expect(Validators.passwordTooShort('a-long-passphrase'), isFalse);
      expect(Validators.passwordCommon('123456789012'), isTrue);
      expect(Validators.passwordCommon('aaaaaaaaaaaaaaa'), isTrue);
      expect(Validators.passwordCommon('دواء-فايض-للخير-2026'), isFalse);
    });

    test('Egyptian mobile normalisation incl. Arabic-Indic digits', () {
      expect(Validators.egyptianMobileE164('01012345678'), '+201012345678');
      expect(Validators.egyptianMobileE164('+20 101 234 5678'), '+201012345678');
      expect(Validators.egyptianMobileE164('00201112345678'), '+201112345678');
      expect(Validators.egyptianMobileE164('٠١٢٢٣٤٥٦٧٨٩'), '+201223456789');
      expect(Validators.egyptianMobileE164('01312345678'), isNull); // invalid prefix
      expect(Validators.egyptianMobileE164('0101234'), isNull);
    });

    test('expiry must be at least two months after the current month (mirrors rules)', () {
      final now = DateTime.utc(2026, 12, 6);
      expect(Validators.expiryAcceptable(2026, 12, now: now), isFalse);
      expect(Validators.expiryAcceptable(2027, 1, now: now), isFalse);
      expect(Validators.expiryAcceptable(2027, 2, now: now), isTrue);
      expect(Validators.expiryAcceptable(2025, 6, now: now), isFalse);
    });

    test('clean strips control characters and collapses whitespace', () {
      expect(Validators.clean('  a\u0000b \n\t c  '), 'a b c');
    });

    test('there are 27 governorates', () => expect(egyptGovernorates.toSet().length, 27));
  });

  group('Workflow mirrors the database transitions', () {
    Set<RequestStatus> t(UserRole r, RequestStatus s, {bool d = false}) =>
        Workflow.requestTargets(r, s, dispensingEnabled: d);

    test('beneficiaries and donors have no staff transitions', () {
      for (final s in RequestStatus.values) {
        expect(t(UserRole.beneficiary, s), isEmpty);
        expect(t(UserRole.donor, s), isEmpty);
      }
    });

    test('doctor acts only during medical review and never approves', () {
      expect(t(UserRole.doctor, RequestStatus.medicalReview),
          {RequestStatus.pharmacyReview, RequestStatus.needsInfo, RequestStatus.rejected});
      for (final s in RequestStatus.values.where((s) => s != RequestStatus.medicalReview)) {
        expect(t(UserRole.doctor, s), isEmpty);
      }
      expect(t(UserRole.doctor, RequestStatus.medicalReview).contains(RequestStatus.approved), isFalse);
    });

    test('charity cannot approve or reject', () {
      for (final s in RequestStatus.values) {
        final targets = t(UserRole.charity, s);
        expect(targets.contains(RequestStatus.approved), isFalse);
        expect(targets.contains(RequestStatus.rejected), isFalse);
      }
    });

    test('dispensing is gated by the platform flag', () {
      expect(t(UserRole.pharmacist, RequestStatus.approved), isEmpty);
      expect(t(UserRole.pharmacist, RequestStatus.approved, d: true), {RequestStatus.fulfilled});
    });

    test('only admins resolve appeals', () {
      expect(t(UserRole.pharmacist, RequestStatus.appealed), isEmpty);
      expect(t(UserRole.admin, RequestStatus.appealed), {RequestStatus.underReview, RequestStatus.rejected});
    });

    test('donations: only the pharmacist acts; acceptance precedes availability', () {
      Set<DonationStatus> d(UserRole r, DonationStatus s, {bool disp = false}) =>
          Workflow.donationTargets(r, s, dispensingEnabled: disp);
      expect(d(UserRole.doctor, DonationStatus.submitted), isEmpty);
      expect(d(UserRole.donor, DonationStatus.submitted), isEmpty);
      expect(d(UserRole.pharmacist, DonationStatus.submitted).contains(DonationStatus.available), isFalse);
      expect(d(UserRole.pharmacist, DonationStatus.received), {DonationStatus.available, DonationStatus.rejected});
      expect(d(UserRole.pharmacist, DonationStatus.available), {DonationStatus.withdrawnByFacility});
      expect(d(UserRole.pharmacist, DonationStatus.available, disp: true).contains(DonationStatus.dispensed), isTrue);
    });
  });

  group('Risk signals are advisory', () {
    test('flags duplicates, volume and missing prescription', () {
      final s = RiskRules.evaluate(const RiskInput(
        requiresPrescription: true,
        prescriptionFiles: 0,
        otherRequestsWithSameHash: 2,
        requestsByUserLast30Days: 5,
      ));
      expect(s, containsAll(RiskSignal.values));
    });

    test('clean request produces no signals', () {
      expect(
        RiskRules.evaluate(const RiskInput(
          requiresPrescription: true,
          prescriptionFiles: 1,
          otherRequestsWithSameHash: 0,
          requestsByUserLast30Days: 1,
        )),
        isEmpty,
      );
    });
  });
}
