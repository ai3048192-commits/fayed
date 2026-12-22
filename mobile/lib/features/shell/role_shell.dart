import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/tokens.dart';
import '../../domain/enums.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../account/account_screens.dart';
import '../admin/admin_screen.dart';
import '../catalog/catalog_screens.dart';
import '../donations/donation_screens.dart';
import '../home/home_screen.dart';
import '../notifications/notifications_screen.dart';
import '../requests/request_screens.dart';
import '../staff/staff_screens.dart';
import 'fayed_nav_bar.dart';

class _Tab {
  const _Tab(this.icon, this.label, this.page);
  final IconData icon;
  final String label;
  final Widget page;
}

/// Bottom navigation tailored to each account type.
class RoleShell extends ConsumerStatefulWidget {
  const RoleShell({super.key});

  @override
  ConsumerState<RoleShell> createState() => _RoleShellState();
}

class _RoleShellState extends ConsumerState<RoleShell> {
  int _index = 0;
  UserRole? _lastRole;

  List<_Tab> _tabs(UserRole role) {
    final l = context.l10n;
    final account = _Tab(AppIcons.user, l.navAccount, const AccountScreen());
    final alerts = _Tab(AppIcons.bell, l.navNotifications, const NotificationsScreen());
    return switch (role) {
      UserRole.beneficiary => [
          _Tab(AppIcons.home, l.navHome, HomeScreen(onOpenTab: _go)),
          _Tab(AppIcons.search, l.navSearch, const SearchScreen()),
          _Tab(AppIcons.file, l.navMyRequests, const MyRequestsScreen()),
          alerts,
          account,
        ],
      UserRole.donor => [
          _Tab(AppIcons.home, l.navHome, HomeScreen(onOpenTab: _go)),
          _Tab(AppIcons.add, l.navDonate, const DonateIntroScreen()),
          _Tab(AppIcons.packageCheck, l.navMyDonations, const MyDonationsScreen()),
          alerts,
          account,
        ],
      UserRole.pharmacist || UserRole.doctor || UserRole.charity => [
          _Tab(AppIcons.dashboard, l.navDashboard, StaffDashboardScreen(onOpenTab: _go)),
          _Tab(AppIcons.tasks, l.navTasks, const StaffTasksScreen()),
          _Tab(AppIcons.history, l.navHistory, const StaffHistoryScreen()),
          alerts,
          account,
        ],
      UserRole.admin => [
          _Tab(AppIcons.dashboard, l.navAdmin, const AdminScreen(embedded: true)),
          _Tab(AppIcons.search, l.navSearch, const SearchScreen()),
          alerts,
          account,
        ],
    };
  }

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    if (user == null) return const Scaffold(body: SizedBox.shrink());
    if (_lastRole != user.role) {
      _lastRole = user.role;
      _index = 0;
    }
    final tabs = _tabs(user.role);
    final unread = ref.watch(unreadCountProvider);
    final i = _index.clamp(0, tabs.length - 1);

    return Scaffold(
      body: AnimatedSwitcher(
        duration: Motion.of(context, Motion.base),
        switchInCurve: Motion.standard,
        child: KeyedSubtree(key: ValueKey('${user.role.name}-$i'), child: tabs[i].page),
      ),
      bottomNavigationBar: FayedNavBar(
        selectedIndex: i,
        onSelected: (n) {
          if (n == i) return;
          HapticFeedback.selectionClick();
          _go(n);
        },
        items: [
          for (final t in tabs)
            FayedNavItem(
              icon: t.icon,
              label: t.label,
              badge: t.icon == AppIcons.bell ? unread : 0,
            ),
        ],
      ),
    );
  }
}
