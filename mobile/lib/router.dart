import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'domain/enums.dart';
import 'features/account/account_screens.dart';
import 'features/account/professional_screens.dart';
import 'features/admin/admin_manage_screens.dart';
import 'features/admin/admin_screen.dart';
import 'features/auth/auth_screens.dart';
import 'features/auth/otp_screen.dart';
import 'features/auth/phone_login_screen.dart';
import 'features/auth/status_screens.dart';
import 'features/catalog/catalog_screens.dart';
import 'features/donations/donation_screens.dart';
import 'features/engagement/campaign_screens.dart';
import 'features/engagement/donation_guide_screen.dart';
import 'features/engagement/expiring_stock_screen.dart';
import 'features/engagement/handover_screens.dart';
import 'features/engagement/impact_screen.dart';
import 'features/engagement/reminders_screen.dart';
import 'features/engagement/waitlist_screen.dart';
import 'features/map/locations_screen.dart';
import 'data/engagement_models.dart';
import 'features/info/info_screens.dart';
import 'features/notifications/notifications_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/requests/request_screens.dart';
import 'features/shell/role_shell.dart';
import 'features/splash/splash_screen.dart';
import 'features/staff/facility_tools_screens.dart';
import 'features/staff/review_screens.dart';
import 'state/providers.dart';
import 'ui/app_config_gate.dart';

/// Information pages: open to everyone, before and after sign-in, and also
/// to pending or suspended accounts.
const _infoPaths = {
  '/info', '/about', '/page', '/legal', '/privacy', '/faq', '/guide', '/support', '/contact', '/locations', '/feedback',
  '/donation-guide',
};

/// Pages that are reachable without signing in.
const _publicPaths = {'/login', '/register', '/onboarding', ..._infoPaths};

/// Pages a pending professional may open while awaiting approval.
const _pendingPaths = {'/pending', '/professional', '/facility/register', '/settings', '/notifications', ..._infoPaths};

CustomTransitionPage<void> _fade(GoRouterState s, Widget child) => CustomTransitionPage(
      key: s.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 250),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      transitionsBuilder: (context, a, _, c) => MediaQuery.maybeDisableAnimationsOf(context) == true
          ? c
          : FadeTransition(opacity: CurvedAnimation(parent: a, curve: Curves.easeOutCubic), child: c),
    );

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authStateProvider, (_, _) => refresh.value++);
  ref.listen(currentUserProvider, (_, _) => refresh.value++);
  ref.listen(appPrefsProvider.select((p) => p.onboardingSeen), (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  String? redirect(BuildContext context, GoRouterState state) {
    final loc = state.matchedLocation;
    final top = '/${loc.split('/').where((s) => s.isNotEmpty).firstOrNull ?? ''}';
    final auth = ref.read(authStateProvider);
    final userDoc = ref.read(currentUserProvider);
    final onboardingSeen = ref.read(appPrefsProvider).onboardingSeen;

    if (auth.isLoading) return loc == '/splash' ? null : '/splash';
    final user = auth.value;

    if (user == null) {
      if (!onboardingSeen) return loc == '/onboarding' ? null : '/onboarding';
      return _publicPaths.contains(top) ? null : '/login';
    }

    if (userDoc.isLoading && !userDoc.hasValue) return loc == '/splash' ? null : '/splash';
    final profile = userDoc.value;
    if (profile == null) return loc == '/role' ? null : '/role';

    switch (profile.status) {
      case AccountStatus.pending:
        return _pendingPaths.contains(top) ? null : '/pending';
      case AccountStatus.suspended || AccountStatus.rejected:
        return loc == '/suspended' || _infoPaths.contains(top) ? null : '/suspended';
      case AccountStatus.active:
        if (const {'/splash', '/login', '/register', '/role', '/onboarding', '/pending', '/suspended', '/'}
                .contains(loc) ||
            top == '/login') {
          return '/home';
        }
        if (top == '/admin' && profile.role != UserRole.admin) return '/home';
        if (top == '/review' && !(profile.role.isStaff || profile.role == UserRole.admin)) return '/home';
        if (top == '/handover' && profile.role != UserRole.pharmacist) return '/home';
        if ((top == '/facility-stock' || top == '/facility-report') &&
            !const {UserRole.pharmacist, UserRole.charity}.contains(profile.role)) {
          return '/home';
        }
        if (top == '/expiring' &&
            !const {UserRole.pharmacist, UserRole.charity, UserRole.admin}.contains(profile.role)) {
          return '/home';
        }
        if (loc.startsWith('/campaigns/') && !const {UserRole.charity, UserRole.admin}.contains(profile.role)) {
          return '/campaigns';
        }
        return null;
    }
  }

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: redirect,
    routes: [
      GoRoute(path: '/', redirect: (_, _) => '/home'),
      GoRoute(path: '/splash', pageBuilder: (_, s) => _fade(s, const SplashScreen())),
      GoRoute(path: '/onboarding', pageBuilder: (_, s) => _fade(s, const OnboardingScreen())),
      GoRoute(path: '/login', pageBuilder: (_, s) => _fade(s, const LoginScreen())),
      GoRoute(path: '/register', builder: (_, _) => const FeatureGate(feature: 'registration', child: RegisterScreen())),
      GoRoute(path: '/role', pageBuilder: (_, s) => _fade(s, const RoleSelectScreen())),
      GoRoute(path: '/pending', pageBuilder: (_, s) => _fade(s, const PendingScreen())),
      GoRoute(path: '/suspended', pageBuilder: (_, s) => _fade(s, const SuspendedScreen())),
      GoRoute(path: '/home', pageBuilder: (_, s) => _fade(s, const RoleShell())),
      GoRoute(path: '/otp', builder: (_, _) => const OtpScreen()),
      GoRoute(path: '/login/phone', builder: (_, _) => const PhoneLoginScreen()),
      GoRoute(path: '/impact', builder: (_, _) => const ImpactScreen()),
      GoRoute(path: '/invite', builder: (_, _) => const InviteScreen()),
      GoRoute(path: '/waitlist', builder: (_, _) => const WaitlistScreen()),
      GoRoute(path: '/reminders', builder: (_, _) => const RemindersScreen()),
      GoRoute(path: '/campaigns', builder: (_, _) => const CampaignsScreen()),
      GoRoute(path: '/campaigns/new', builder: (_, _) => const CampaignFormScreen()),
      GoRoute(
        path: '/campaigns/edit',
        builder: (_, s) => CampaignFormScreen(existing: s.extra is Campaign ? s.extra! as Campaign : null),
      ),
      GoRoute(
        path: '/donation-guide',
        builder: (_, s) => DonationGuideScreen(showDonateButton: s.uri.queryParameters['donate'] != '0'),
      ),
      GoRoute(path: '/handover/scan', builder: (_, _) => const HandoverScanScreen()),
      GoRoute(path: '/expiring', builder: (_, _) => const ExpiringStockScreen()),
      GoRoute(path: '/facility-stock', builder: (_, _) => const StaffInventoryScreen()),
      GoRoute(path: '/facility-report', builder: (_, _) => const StaffReportScreen()),
      GoRoute(path: '/search', builder: (_, _) => const SearchScreen(standalone: true)),
      GoRoute(path: '/catalog/:id', builder: (_, s) => CatalogDetailScreen(id: s.pathParameters['id']!)),
      GoRoute(
        path: '/donate',
        builder: (_, s) => FeatureGate(
          feature: 'donations',
          child: DonateScreen(
            initialName: s.uri.queryParameters['name'],
            campaignId: s.uri.queryParameters['campaign'],
          ),
        ),
      ),
      GoRoute(path: '/donations/:id', builder: (_, s) => DonationDetailScreen(id: s.pathParameters['id']!)),
      GoRoute(
        path: '/request/new',
        builder: (_, s) => FeatureGate(
          feature: 'requests',
          child: NewRequestScreen(
            catalogItemId: s.uri.queryParameters['catalog'],
            initialName: s.uri.queryParameters['name'],
          ),
        ),
      ),
      GoRoute(path: '/requests/:id', builder: (_, s) => RequestDetailScreen(id: s.pathParameters['id']!)),
      GoRoute(path: '/review/request/:id', builder: (_, s) => ReviewRequestScreen(id: s.pathParameters['id']!)),
      GoRoute(path: '/review/donation/:id', builder: (_, s) => ReviewDonationScreen(id: s.pathParameters['id']!)),
      GoRoute(path: '/notifications', builder: (_, _) => const NotificationsScreen(standalone: true)),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(path: '/support', builder: (_, _) => const HelpListScreen(kind: 'faq')),
      GoRoute(path: '/faq', builder: (_, _) => const HelpListScreen(kind: 'faq')),
      GoRoute(path: '/guide', builder: (_, _) => const HelpListScreen(kind: 'guide')),
      GoRoute(path: '/info', builder: (_, _) => const InfoHubScreen()),
      GoRoute(path: '/page/:slug', builder: (_, s) => ContentPageScreen(slug: s.pathParameters['slug']!)),
      GoRoute(path: '/privacy', builder: (_, _) => const PrivacySecurityScreen()),
      GoRoute(path: '/contact', builder: (_, _) => const ContactScreen()),
      GoRoute(path: '/locations', builder: (_, _) => const LocationsScreen()),
      GoRoute(path: '/feedback', builder: (_, _) => const FeedbackScreen()),
      GoRoute(
        path: '/report',
        builder: (_, s) => ReportScreen(
          targetType: s.uri.queryParameters['type'] ?? 'app',
          targetId: s.uri.queryParameters['id'] ?? '',
        ),
      ),
      GoRoute(path: '/about', builder: (_, _) => const AboutAppScreen(version: appVersion)),
      GoRoute(path: '/legal/:doc', builder: (_, s) => ContentPageScreen(slug: s.pathParameters['doc']!)),
      GoRoute(path: '/professional', builder: (_, _) => const ProfessionalProfileScreen()),
      GoRoute(path: '/facility/register', builder: (_, _) => const FacilityRegisterScreen()),
      GoRoute(path: '/admin', builder: (_, _) => const AdminScreen()),
      GoRoute(path: '/admin/manage', builder: (_, _) => const AdminManageScreen()),
      GoRoute(path: '/admin/pages', builder: (_, _) => const AdminPagesScreen()),
      GoRoute(path: '/admin/help/:kind', builder: (_, s) => AdminHelpScreen(kind: s.pathParameters['kind'] == 'guide' ? 'guide' : 'faq')),
      GoRoute(path: '/admin/contact', builder: (_, _) => const AdminContactScreen()),
      GoRoute(path: '/admin/feedback', builder: (_, _) => const AdminFeedbackScreen()),
      GoRoute(path: '/admin/bans', builder: (_, _) => const AdminBansScreen()),
      GoRoute(path: '/admin/locations', builder: (_, _) => const AdminLocationsScreen()),
    ],
  );
});
