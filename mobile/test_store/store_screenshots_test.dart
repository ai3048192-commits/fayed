// Store screenshots from the REAL app screens, rendered by Flutter with
// synthetic sample data (no backend, no real users). Not part of `flutter test`
// (lives outside test/). Run:
//
//   flutter test test_store/store_screenshots_test.dart
//
// Output: ../store-submission/_raw/ (RGBA PNG). tool/finalize_store_assets.ps1
// then flattens them to 24-bit PNG (stores refuse alpha) and copies them into
// the store folders.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:fayed/core/design/theme.dart';
import 'package:fayed/data/content_models.dart';
import 'package:fayed/data/engagement_models.dart';
import 'package:fayed/data/models.dart';
import 'package:fayed/data/repositories/content_repository.dart';
import 'package:fayed/data/repositories/donation_repository.dart';
import 'package:fayed/data/repositories/engagement_repository.dart';
import 'package:fayed/data/repositories/request_repository.dart';
import 'package:fayed/data/repositories/user_repository.dart';
import 'package:fayed/features/catalog/catalog_screens.dart';
import 'package:fayed/features/engagement/campaign_screens.dart' show runningCampaignsProvider;
import 'package:fayed/features/home/home_screen.dart';
import 'package:fayed/features/info/info_screens.dart';
import 'package:fayed/features/requests/request_screens.dart';
import 'package:fayed/features/staff/facility_tools_screens.dart';
import 'package:fayed/l10n/app_localizations.dart';
import 'package:fayed/l10n/delegates.dart';
import 'package:fayed/state/providers.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const outDir = '../store-submission/_raw';
final now = DateTime(2026, 12, 20, 10);

// ---------------------------------------------------------------- sample data
Facility fac(String id, String ar, String en, {bool charity = false}) => Facility.fromRow({
      'id': id, 'name': _loc == 'ar' ? ar : en, 'type': charity ? 'charity' : 'pharmacy',
      'governorate': _loc == 'ar' ? 'القاهرة' : 'Cairo', 'address': '', 'phone': '', 'status': 'approved',
    });
String _loc = 'ar';

List<Facility> facilities() => [
      fac('f1', 'صيدلية الأمل', 'Al Amal Pharmacy'),
      fac('f2', 'جمعية الخير', 'Al Khair Charity', charity: true),
    ];

CatalogItem item(String id, String name, String ing, String strength, String form, int y, int m) => CatalogItem.fromRow({
      'donation_id': id, 'medicine_name': name, 'active_ingredient': ing, 'strength': strength,
      'dosage_form': form, 'category': '', 'expiry_year': y, 'expiry_month': m, 'facility_id': 'f1',
      'facility_name': _loc == 'ar' ? 'صيدلية الأمل' : 'Al Amal Pharmacy', 'governorate': _loc == 'ar' ? 'القاهرة' : 'Cairo',
      'listed_at': now.toIso8601String(),
    });

List<CatalogItem> catalog() => [
      item('d1', 'Panadol', 'paracetamol', '500mg', 'tablets', 2028, 6),
      item('d2', 'Augmentin', 'amoxicillin + clavulanic acid', '1g', 'tablets', 2027, 9),
      item('d3', 'Concor', 'bisoprolol', '5mg', 'tablets', 2028, 1),
      item('d4', 'Glucophage', 'metformin', '850mg', 'tablets', 2027, 11),
      item('d5', 'Ventolin', 'salbutamol', '100mcg', 'inhaler', 2027, 8),
    ];

MedRequest request(String status) => MedRequest.fromRow({
      'id': 'r1', 'beneficiary_id': 'u1', 'medicine_name': 'Concor', 'active_ingredient': 'bisoprolol',
      'strength': '5mg', 'dosage_form': 'tablets', 'quantity': 2, 'governorate': _loc == 'ar' ? 'القاهرة' : 'Cairo',
      'facility_id': 'f1', 'status': status, 'requires_prescription': true, 'prescription_files': 1,
      'created_at': now.subtract(const Duration(days: 3)).toIso8601String(),
      'updated_at': now.toIso8601String(),
    });

List<TimelineEvent> sampleEvents() => [
      TimelineEvent.fromRow({'status': 'submitted', 'actor_role': 'beneficiary', 'created_at': now.subtract(const Duration(days: 3)).toIso8601String()}),
      TimelineEvent.fromRow({'status': 'under_review', 'actor_role': 'pharmacist', 'created_at': now.subtract(const Duration(days: 2)).toIso8601String()}),
      TimelineEvent.fromRow({'status': 'approved', 'actor_role': 'pharmacist', 'created_at': now.subtract(const Duration(days: 1)).toIso8601String()}),
    ];

Donation donation() => Donation.fromRow({
      'id': 'dn1', 'donor_id': 'u1', 'medicine_name': 'Glucophage', 'active_ingredient': 'metformin', 'strength': '850mg',
      'dosage_form': 'tablets', 'quantity': 3, 'expiry_year': 2027, 'expiry_month': 11, 'governorate': 'القاهرة',
      'dropoff_facility_id': 'f1', 'photo_count': 2, 'status': 'accepted',
      'created_at': now.subtract(const Duration(days: 2)).toIso8601String(), 'updated_at': now.toIso8601String(),
    });

// ------------------------------------------------------------- fake backends
class FakeCatalog implements CatalogRepository {
  @override
  Stream<List<CatalogItem>> watch({String governorate = '', String query = '', int limit = 60}) =>
      Stream.value(catalog().take(limit).toList());
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FakeFacilities implements FacilityRepository {
  @override
  Stream<List<Facility>> approved({String? governorate}) => Stream.value(facilities());
  @override
  Future<Facility?> get(String id) async => facilities().firstWhere((f) => f.id == id);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FakeRequests implements RequestRepository {
  FakeRequests(this.status);
  final String status;
  @override
  Stream<List<MedRequest>> mine(String uid) => Stream.value([request(status)]);
  @override
  Stream<MedRequest?> watch(String id) => Stream.value(request(status));
  @override
  Stream<List<TimelineEvent>> events(String id) => Stream.value(sampleEvents());
  @override
  Stream<RequestContact?> contact(String id) => Stream.value(null);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FakeDonations implements DonationRepository {
  @override
  Stream<List<Donation>> mine(String uid) => Stream.value([donation()]);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FakeEngagement implements EngagementRepository {
  @override
  Stream<Handover?> handover(String requestId) =>
      Stream.value(Handover.fromRow({'request_id': requestId, 'code': 'A7F3C91E4B2D'}));
  @override
  Future<List<Campaign>> campaigns({bool all = false}) async => const [];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FakeContent implements ContentRepository {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

AppPage transparencyPage() {
  final sql = File('../supabase/migrations/20261222300000_transparency_pages.sql').readAsStringSync();
  final m = RegExp(r"\('transparency', '((?:[^']|'')*)', '((?:[^']|'')*)',\s*'((?:[^']|'')*)',\s*'((?:[^']|'')*)'\)")
      .firstMatch(sql)!;
  String u(String s) => s.replaceAll("''", "'");
  return AppPage(slug: 'transparency', titleAr: u(m[1]!), titleEn: u(m[2]!), bodyAr: u(m[3]!), bodyEn: u(m[4]!), updatedAt: now);
}

List overrides({required String role, String requestStatus = 'approved'}) {
  final user = AppUser.fromRow({
    'id': 'u1', 'display_name': _loc == 'ar' ? 'سارة' : 'Sara', 'role': role, 'account_status': 'active',
    'governorate': _loc == 'ar' ? 'القاهرة' : 'Cairo', 'facility_id': role == 'pharmacist' ? 'f1' : null,
    'created_at': now.toIso8601String(),
  });
  return [
    onlineProvider.overrideWith((_) => Stream.value(true)),
    currentUserProvider.overrideWith((_) => Stream.value(user)),
    currentUidProvider.overrideWithValue('u1'),
    unreadCountProvider.overrideWithValue(2),
    platformSettingsProvider.overrideWith((_) => Stream.value(const PlatformSettings(dispensingEnabled: true))),
    catalogRepoProvider.overrideWithValue(FakeCatalog()),
    facilityRepoProvider.overrideWithValue(FakeFacilities()),
    requestRepoProvider.overrideWithValue(FakeRequests(requestStatus)),
    donationRepoProvider.overrideWithValue(FakeDonations()),
    engagementRepoProvider.overrideWithValue(FakeEngagement()),
    contentRepoProvider.overrideWithValue(FakeContent()),
    runningCampaignsProvider.overrideWith((ref, gov) async => const <Campaign>[]),
    pageProvider.overrideWith((ref, slug) => Stream.value(slug == 'transparency' ? transparencyPage() : null)),
    facilityInventoryProvider.overrideWith((ref, view) async => {
          'totals': {'free': 9, 'reserved': 4, 'expiring': 2},
          'items': [
            for (final (i, c) in catalog().indexed)
              {
                'donation_id': c.id, 'medicine_name': c.medicineName, 'strength': c.strength,
                'expiry_year': c.expiryYear, 'expiry_month': c.expiryMonth, 'months_left': i == 4 ? 2 : 10 + i,
                'expired': false, 'free': 2 + i % 2, 'reserved': i % 3, 'consumed': i,
              },
          ],
        }),
    facilityReportProvider.overrideWith((ref, days) async => {
          'donations': {'received': 18}, 'requests': {'received': 23, 'open_now': 5},
          'handovers': {'count': 14, 'avg_hours_from_request': '31.5'},
          'stock': {'boxes_handed_over': 26, 'substitutes_approved': 3, 'reservations_released': 1},
          'inventory': {'free': 9, 'reserved': 4},
        }),
  ];
}

// ------------------------------------------------------------------ screens
class Shot {
  const Shot(this.id, this.role, this.screen, this.titleAr, this.titleEn, {this.requestStatus = 'approved'});
  final String id;
  final String role;
  final Widget Function() screen;
  final String titleAr;
  final String titleEn;
  final String requestStatus;
}

Widget _scaffolded(Widget w) => Scaffold(body: SafeArea(child: w));

final shots = <Shot>[
  Shot('01-home-donor', 'donor', () => _scaffolded(HomeScreen(onOpenTab: (_) {})),
      'تبرّع بأدويتك الزائدة لمن يحتاجها', 'Donate your surplus medicine to someone who needs it'),
  Shot('02-search', 'beneficiary', () => const SearchScreen(standalone: true),
      'ابحث عن الأدوية المتاحة في محافظتك', 'Find medicines available near you'),
  Shot('03-request-qr', 'beneficiary', () => const RequestDetailScreen(id: 'r1'),
      'تابع طلبك واستلم دواءك بإيصال QR', 'Track your request and pick up with a QR receipt'),
  Shot('04-home-beneficiary', 'beneficiary', () => _scaffolded(HomeScreen(onOpenTab: (_) {})),
      'كل خدماتك في مكان واحد', 'Everything you need in one place'),
  Shot('05-transparency', 'donor', () => const ContentPageScreen(slug: 'transparency'),
      'مراجعة صيدلي مرخّص لكل تبرع', 'Every donation is checked by a licensed pharmacist'),
  Shot('06-facility-stock', 'pharmacist', () => const StaffInventoryScreen(),
      'أدوات للصيدليات والجمعيات لإدارة المخزون', 'Stock tools for pharmacies and charities'),
];

// Device canvases (physical px) and the logical size the app is laid out at.
class Device {
  const Device(this.id, this.w, this.h, this.dpr);
  final String id;
  final int w, h;
  final double dpr;
}

const rawDevices = [
  Device('iphone-6.9', 1320, 2868, 3), // App Store 6.9"
  Device('iphone-6.5', 1284, 2778, 3), // App Store 6.5"
  Device('ipad-13', 2048, 2732, 2), // App Store iPad 13"
  Device('android-phone', 1080, 1920, 2.625), // Google Play phone 9:16
];

// ------------------------------------------------------------------ helpers
Future<void> loadFonts() async {
  Future<void> fam(String family, List<String> assets) async {
    final loader = FontLoader(family);
    for (final a in assets) {
      loader.addFont(rootBundle.load(a));
    }
    await loader.load();
  }

  await fam('IBMPlexSansArabic', [
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) 'assets/fonts/IBMPlexSansArabic-$w.ttf',
  ]);
  await fam('MaterialIcons', ['fonts/MaterialIcons-Regular.otf']);
  await fam('packages/lucide_icons_flutter/Lucide', ['packages/lucide_icons_flutter/assets/lucide.ttf']);
  for (final w in [100, 200, 300, 400, 500, 600]) {
    await fam('packages/lucide_icons_flutter/Lucide$w', ['packages/lucide_icons_flutter/assets/build_font/LucideVariable-w$w.ttf']);
  }
}

Future<void> precacheAll(WidgetTester t) async {
  await t.runAsync(() async {
    for (final e in find.byType(Image).evaluate().toList()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await t.pump(const Duration(milliseconds: 500));
}

Future<void> capture(WidgetTester t, GlobalKey key, String path, double dpr) async {
  await t.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await boundary.toImage(pixelRatio: dpr);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    final f = File(path)..createSync(recursive: true);
    f.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Widget appFor(Shot s, Locale locale) => ProviderScope(
      overrides: overrides(role: s.role, requestStatus: s.requestStatus).cast(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: locale,
        theme: FayedTheme.light(),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: s.screen(),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    await loadFonts();
  });

  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final s in shots) {
      for (final d in rawDevices) {
        testWidgets('${locale.languageCode} ${s.id} ${d.id}', (t) async {
          _loc = locale.languageCode;
          t.view.physicalSize = Size(d.w.toDouble(), d.h.toDouble());
          t.view.devicePixelRatio = d.dpr;
          t.view.padding = FakeViewPadding(top: 24 * d.dpr, bottom: 16 * d.dpr);
          addTearDown(t.view.reset);
          final key = GlobalKey();
          await t.pumpWidget(RepaintBoundary(key: key, child: appFor(s, locale)));
          await t.pump(const Duration(milliseconds: 300));
          await precacheAll(t);
          await t.pump(const Duration(seconds: 2)); // let entrance animations finish
          await capture(t, key, '$outDir/screens/${locale.languageCode}/${d.id}/${s.id}.png', d.dpr);
        });
      }
    }
  }
}
