// Design-system widget tests: RTL layout, light/dark themes, accessibility
// guidelines (tap targets, labels, contrast) and state widgets.

import 'package:fayed/core/design/app_icons.dart';
import 'package:fayed/core/design/theme.dart';
import 'package:fayed/core/design/tokens.dart';
import 'package:fayed/data/models.dart';
import 'package:fayed/l10n/app_localizations.dart';
import 'package:fayed/l10n/delegates.dart';
import 'package:fayed/state/providers.dart';
import 'package:fayed/ui/labels.dart';
import 'package:fayed/ui/widgets/buttons.dart';
import 'package:fayed/ui/widgets/cards.dart';
import 'package:fayed/ui/widgets/states.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget host(Widget child, {Locale locale = const Locale('ar'), ThemeMode mode = ThemeMode.light}) {
  return ProviderScope(
    overrides: [onlineProvider.overrideWith((_) => Stream.value(true))],
    child: MaterialApp(
      locale: locale,
      theme: FayedTheme.light(),
      darkTheme: FayedTheme.dark(),
      themeMode: mode,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      home: Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: child)),
    ),
  );
}

const item = CatalogItem(
  id: 'c1',
  medicineName: 'Concor 5mg',
  dosageForm: 'tablets',
  strength: '5 mg',
  expiryYear: 2028,
  expiryMonth: 8,
  facilityId: 'f1',
  facilityName: 'صيدلية الشفاء',
  governorate: 'القاهرة',
);

void main() {
  testWidgets('Arabic locale lays out right-to-left', (t) async {
    await t.pumpWidget(host(const MedicineCard(item: item)));
    await t.pumpAndSettle();
    final ctx = t.element(find.byType(MedicineCard));
    expect(Directionality.of(ctx), TextDirection.rtl);
    // In RTL the leading icon tile sits to the right of the medicine name.
    final iconX = t.getCenter(find.byIcon(AppIcons.pill)).dx;
    final nameX = t.getCenter(find.text('Concor 5mg')).dx;
    expect(iconX, greaterThan(nameX));
    expect(find.text('متاح للمستفيدين'), findsOneWidget);
  });

  testWidgets('English locale lays out left-to-right', (t) async {
    await t.pumpWidget(host(const MedicineCard(item: item), locale: const Locale('en')));
    await t.pumpAndSettle();
    expect(Directionality.of(t.element(find.byType(MedicineCard))), TextDirection.ltr);
    expect(find.text('Available'), findsOneWidget);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('components meet a11y guidelines in ${mode.name} mode', (t) async {
      final handle = t.ensureSemantics();
      var tapped = 0;
      await t.pumpWidget(host(
        Column(children: [
          PrimaryButton(label: 'إرسال', onPressed: () => tapped++),
          const SizedBox(height: Space.x3),
          const StatusBadge(label: 'قيد المراجعة', tone: Tone.warning),
          const SizedBox(height: Space.x3),
          const MedicineCard(item: item),
          const InfoBanner(text: 'تنبيه', tone: Tone.error),
        ]),
        mode: mode,
      ));
      await t.pumpAndSettle();
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(t, meetsGuideline(textContrastGuideline));
      await t.tap(find.text('إرسال'));
      expect(tapped, 1);
      handle.dispose();
    });
  }

  testWidgets('PrimaryButton shows a spinner and ignores taps while loading', (t) async {
    var tapped = 0;
    await t.pumpWidget(host(PrimaryButton(label: 'حفظ', loading: true, onPressed: () => tapped++)));
    await t.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await t.tap(find.byType(PrimaryButton));
    expect(tapped, 0);
  });

  testWidgets('ErrorState never shows raw exception text', (t) async {
    await t.pumpWidget(host(ErrorState(error: Exception('SQL stack trace secret'), onRetry: () {})));
    await t.pumpAndSettle();
    expect(find.textContaining('secret'), findsNothing);
    expect(find.text('حدث خطأ غير متوقع. حاول مرة أخرى.'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
  });

  testWidgets('EmptyState renders title, body and action', (t) async {
    var tapped = false;
    await t.pumpWidget(host(EmptyState(
      icon: AppIcons.inbox,
      title: 'لا توجد طلبات',
      body: 'نص',
      actionLabel: 'ابدأ',
      onAction: () => tapped = true,
    )));
    await t.pumpAndSettle();
    await t.tap(find.text('ابدأ'));
    expect(tapped, isTrue);
  });

  testWidgets('Skeleton is static when reduce-motion is on', (t) async {
    await t.pumpWidget(MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: host(const Skeleton(width: 100)),
    ));
    await t.pump();
    // No running animation means pumpAndSettle completes immediately.
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byType(Skeleton), findsOneWidget);
  });

  test('theme exposes brand tokens', () {
    final light = FayedTheme.light().extension<FayedColors>()!;
    final dark = FayedTheme.dark().extension<FayedColors>()!;
    expect(light.primary, const Color(0xFF116B4D));
    expect(light.background, const Color(0xFFF4FAF6));
    expect(dark.background, const Color(0xFF0D1713));
    expect(dark.primary, const Color(0xFF35B887));
  });
}
