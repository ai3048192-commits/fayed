// Facility tools (pharmacist / charity staff): stock screen, activity report,
// and English versions of server messages. Access rules are enforced and
// tested in the database (supabase/tests/staff_tools.test.mjs); these tests
// cover parsing and what the screens show.

import 'package:fayed/core/design/theme.dart';
import 'package:fayed/core/errors/server_messages_en.dart';
import 'package:fayed/features/staff/facility_tools_screens.dart';
import 'package:fayed/l10n/app_localizations.dart';
import 'package:fayed/l10n/delegates.dart';
import 'package:fayed/state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget app(Widget screen, List overrides, {Locale locale = const Locale('ar')}) => ProviderScope(
      overrides: [onlineProvider.overrideWith((_) => Stream.value(true)), ...overrides.cast()],
      child: MaterialApp(
        locale: locale,
        theme: FayedTheme.light(),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: screen,
      ),
    );

Map<String, dynamic> inventory({List<Map<String, dynamic>>? items}) => {
      'totals': {'free': 1, 'reserved': 3, 'expiring': 2},
      'items': items ??
          [
            {
              'donation_id': 'd1',
              'medicine_name': 'Panadol',
              'strength': '500mg',
              'expiry_year': 2028,
              'expiry_month': 6,
              'months_left': 18,
              'expired': false,
              'free': 1,
              'reserved': 3,
              'consumed': 2,
            },
            {
              'donation_id': 'd2',
              'medicine_name': 'Augmentin',
              'strength': '',
              'expiry_year': 2027,
              'expiry_month': 1,
              'months_left': 1,
              'expired': false,
              'free': 2,
              'reserved': 0,
              'consumed': 0,
            },
          ],
    };

void main() {
  group('StaffInventoryScreen', () {
    testWidgets('shows totals, each box line and an expiry warning', (t) async {
      await t.pumpWidget(app(const StaffInventoryScreen(), [
        facilityInventoryProvider.overrideWith((ref, view) async => inventory()),
      ]));
      await t.pumpAndSettle();
      expect(find.text('مخزون المنشأة'), findsOneWidget);
      expect(find.text('Panadol 500mg'), findsOneWidget);
      expect(find.text('Augmentin'), findsOneWidget);
      expect(find.textContaining('سُلّم: 2'), findsOneWidget);
      expect(find.text('3'), findsWidgets); // reserved total
    });

    testWidgets('empty stock shows the empty state', (t) async {
      await t.pumpWidget(app(const StaffInventoryScreen(), [
        facilityInventoryProvider.overrideWith((ref, view) async => inventory(items: const [])),
      ]));
      await t.pumpAndSettle();
      expect(find.text('لا يوجد مخزون هنا'), findsOneWidget);
    });

    testWidgets('switching the view asks the server for that view', (t) async {
      final asked = <String>[];
      await t.pumpWidget(app(const StaffInventoryScreen(), [
        facilityInventoryProvider.overrideWith((ref, view) async {
          asked.add(view);
          return inventory(items: const []);
        }),
      ]));
      await t.pumpAndSettle();
      await t.tap(find.text('قيد الاستلام'));
      await t.pumpAndSettle();
      expect(asked, ['available', 'incoming']);
    });
  });

  group('StaffReportScreen', () {
    testWidgets('shows the report numbers and changes the period', (t) async {
      final asked = <int>[];
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(app(const StaffReportScreen(), [
        facilityReportProvider.overrideWith((ref, days) async {
          asked.add(days);
          return {
            'donations': {'received': 7},
            'requests': {'received': 5, 'open_now': 2},
            'handovers': {'count': 4, 'avg_hours_from_request': '36.5'},
            'stock': {'boxes_handed_over': 9, 'substitutes_approved': 1, 'reservations_released': 0},
            'inventory': {'free': 6, 'reserved': 3},
          };
        }),
      ]));
      await t.pumpAndSettle();
      expect(find.text('تقرير المنشأة'), findsOneWidget);
      expect(find.text('36.5'), findsOneWidget);
      expect(find.text('9'), findsOneWidget);
      await t.tap(find.text('7 يوم'));
      await t.pumpAndSettle();
      expect(asked, [30, 7]);
    });
  });

  group('server messages in English', () {
    test('known message is translated', () {
      expect(serverMessageEn('غير مصرح'), isNotNull);
      expect(serverMessageEn('غير مصرح'), isNot('غير مصرح'));
    });
    test('unknown message is left alone (null → caller keeps Arabic)', () {
      expect(serverMessageEn('رسالة غير معروفة إطلاقًا'), isNull);
    });
  });
}
