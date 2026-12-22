// Stock matching & reservations (client side) and lock-screen privacy.
// The rules themselves are enforced and tested in the database
// (supabase/tests/inventory.test.mjs, race.test.mjs); these tests cover the
// parsing, the visibility rules and what the pharmacist can tap.

import 'package:fayed/data/models.dart';
import 'package:fayed/data/stock_models.dart';
import 'package:fayed/domain/enums.dart';
import 'package:fayed/features/staff/stock_panel.dart';
import 'package:fayed/state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widgets_test.dart' show host;

Map<String, dynamic> candidate({required String id, required String kind, bool same = true}) => {
      'donation_id': id,
      'medicine_name': kind == 'exact' ? 'Panadol' : 'Adol',
      'active_ingredient': 'paracetamol',
      'strength': '500mg',
      'dosage_form': 'tablets',
      'expiry_year': 2028,
      'expiry_month': 6,
      'months_left': 18,
      'free_quantity': 3,
      'suggested_quantity': 2,
      'facility_name': 'صيدلية الشفاء',
      'same_facility': same,
      'match_kind': kind,
      'reasons': ['نفس المادة الفعالة'],
      'differences': kind == 'exact' ? <String>[] : ['اسم تجاري مختلف'],
    };

Map<String, dynamic> match({Map<String, dynamic>? reservation, bool canReserve = true, bool canSub = true, List<Map<String, dynamic>>? list}) => {
      'request': {'id': 'r1', 'status': 'under_review', 'quantity': 2},
      'reservation': reservation,
      'can_reserve': canReserve,
      'can_approve_substitute': canSub,
      'candidates': list ?? [candidate(id: 'd1', kind: 'exact'), candidate(id: 'd2', kind: 'substitute')],
    };

final request = MedRequest.fromRow({
  'id': 'r1',
  'beneficiary_id': 'b1',
  'medicine_name': 'Panadol',
  'dosage_form': 'tablets',
  'quantity': 2,
  'governorate': 'القاهرة',
  'facility_id': 'f1',
  'status': 'under_review',
  'created_at': '2026-12-01T10:00:00Z',
});

Widget panel(Map<String, dynamic> m) => ProviderScope(
      overrides: [stockMatchProvider('r1').overrideWith((_) async => StockMatch.fromJson(m))],
      child: host(StockPanel(request: request)),
    );

void main() {
  group('StockMatch parsing', () {
    test('reads candidates, kinds and flags', () {
      final m = StockMatch.fromJson(match());
      expect(m.requestQuantity, 2);
      expect(m.candidates, hasLength(2));
      expect(m.candidates.first.exact, isTrue);
      expect(m.candidates.last.exact, isFalse);
      expect(m.candidates.last.differences, contains('اسم تجاري مختلف'));
      expect(m.reservation, isNull);
    });

    test('reads a live reservation', () {
      final m = StockMatch.fromJson(match(reservation: {
        'quantity': 2,
        'match_kind': 'substitute',
        'substitution_note': 'نفس المادة والتركيز',
        'medicine_name': 'Adol',
        'strength': '500mg',
        'dosage_form': 'tablets',
        'expiry_year': 2028,
        'expiry_month': 6,
      }));
      expect(m.reservation!.quantity, 2);
      expect(m.reservation!.exact, isFalse);
      expect(m.reservation!.substitutionNote, isNotEmpty);
    });

    test('tolerates missing or malformed fields', () {
      final m = StockMatch.fromJson({'candidates': 'oops'});
      expect(m.candidates, isEmpty);
      expect(m.canReserve, isFalse);
    });
  });

  group('who sees the stock panel', () {
    test('facility staff and admins during review', () {
      expect(showStockPanel(UserRole.pharmacist, RequestStatus.underReview), isTrue);
      expect(showStockPanel(UserRole.charity, RequestStatus.pharmacyReview), isTrue);
      expect(showStockPanel(UserRole.admin, RequestStatus.approved), isTrue);
    });
    test('never doctors, and not before review or after closing', () {
      expect(showStockPanel(UserRole.doctor, RequestStatus.underReview), isFalse);
      expect(showStockPanel(UserRole.pharmacist, RequestStatus.submitted), isFalse);
      expect(showStockPanel(UserRole.pharmacist, RequestStatus.fulfilled), isFalse);
      expect(showStockPanel(UserRole.pharmacist, RequestStatus.rejected), isFalse);
    });
  });

  group('lock-screen privacy', () {
    test('medical notifications hide their body', () {
      expect(notificationBodyIsPrivate('request_status', 'request'), isTrue);
      expect(notificationBodyIsPrivate('donation_new', 'donation'), isTrue);
      expect(notificationBodyIsPrivate('availability_waitlist', ''), isTrue);
      expect(notificationBodyIsPrivate('risk_flag', 'request'), isTrue);
    });
    test('account and broadcast notifications keep it', () {
      expect(notificationBodyIsPrivate('account_status', 'account'), isFalse);
      expect(notificationBodyIsPrivate('broadcast', ''), isFalse);
    });
  });

  group('StockPanel', () {
    testWidgets('pharmacist can reserve the exact match and approve the substitute', (t) async {
      await t.pumpWidget(panel(match()));
      await t.pumpAndSettle();
      expect(find.text('مطابق'), findsOneWidget);
      expect(find.text('بديل'), findsOneWidget);
      expect(find.text('حجز'), findsNWidgets(2));
      expect(find.text('اسم تجاري مختلف'), findsOneWidget);
    });

    testWidgets('admin cannot reserve a substitute; other facility is not reservable', (t) async {
      await t.pumpWidget(panel(match(canSub: false, list: [
        candidate(id: 'd1', kind: 'exact'),
        candidate(id: 'd2', kind: 'substitute'),
        candidate(id: 'd3', kind: 'exact', same: false),
      ])));
      await t.pumpAndSettle();
      expect(find.text('حجز'), findsOneWidget);
    });

    testWidgets('charity sees suggestions read-only', (t) async {
      await t.pumpWidget(panel(match(canReserve: false, canSub: false)));
      await t.pumpAndSettle();
      expect(find.text('حجز'), findsNothing);
      expect(find.textContaining('للعرض فقط'), findsOneWidget);
    });

    testWidgets('a live reservation hides reserve buttons and offers release', (t) async {
      await t.pumpWidget(panel(match(reservation: {
        'quantity': 2,
        'match_kind': 'exact',
        'medicine_name': 'Panadol',
        'strength': '500mg',
        'dosage_form': 'tablets',
        'expiry_year': 2028,
        'expiry_month': 6,
      })));
      await t.pumpAndSettle();
      expect(find.text('محجوز لهذا الطلب'), findsOneWidget);
      expect(find.text('حجز'), findsNothing);
      expect(find.text('إلغاء الحجز'), findsOneWidget);
    });

    testWidgets('reserve sheet: a substitute needs a 10+ character reason', (t) async {
      await t.pumpWidget(panel(match(list: [candidate(id: 'd2', kind: 'substitute')])));
      await t.pumpAndSettle();
      await t.tap(find.text('حجز'));
      await t.pumpAndSettle();
      final submit = find.widgetWithText(FilledButton, 'حجز').last;
      expect(t.widget<FilledButton>(submit).onPressed, isNull);
      await t.enterText(find.byType(TextField).last, 'نفس المادة والتركيز، تمت المراجعة');
      await t.pump();
      expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'حجز').last).onPressed, isNotNull);
    });
  });
}
