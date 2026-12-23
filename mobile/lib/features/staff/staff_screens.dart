import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/models.dart';
import '../../domain/enums.dart';
import '../../domain/workflow.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/states.dart';

/// Requests visible to the current staff member (scoped exactly as the
/// security rules allow: own facility, or assigned to this doctor).
final staffRequestsProvider = StreamProvider.autoDispose<List<MedRequest>>((ref) {
  final u = ref.watch(currentUserProvider).value;
  if (u == null || !u.isActive) return Stream.value(const []);
  final repo = ref.watch(requestRepoProvider);
  return switch (u.role) {
    UserRole.doctor => repo.forDoctor(u.id),
    UserRole.pharmacist || UserRole.charity => u.facilityId.isEmpty ? Stream.value(const []) : repo.forFacility(u.facilityId),
    _ => Stream.value(const []),
  };
});

final staffDonationsProvider = StreamProvider.autoDispose<List<Donation>>((ref) {
  final u = ref.watch(currentUserProvider).value;
  if (u == null || u.role != UserRole.pharmacist || u.facilityId.isEmpty) return Stream.value(const []);
  return ref.watch(donationRepoProvider).forFacility(u.facilityId);
});

bool _requestActionable(UserRole role, MedRequest r, bool dispensing) =>
    Workflow.requestTargets(role, r.status, dispensingEnabled: dispensing).isNotEmpty;

bool _donationActionable(UserRole role, Donation d, bool dispensing) =>
    d.status.isOpen && Workflow.donationTargets(role, d.status, dispensingEnabled: dispensing).isNotEmpty;

class StaffDashboardScreen extends ConsumerWidget {
  const StaffDashboardScreen({super.key, required this.onOpenTab});
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final user = ref.watch(currentUserProvider).value!;
    final requests = ref.watch(staffRequestsProvider);
    final donations = ref.watch(staffDonationsProvider).value ?? const [];
    final dispensing = ref.watch(platformSettingsProvider).value?.dispensingEnabled ?? false;

    return Scaffold(
      body: SafeArea(
        child: AsyncView(
          value: requests,
          onRetry: () => ref.invalidate(staffRequestsProvider),
          data: (items) {
            int count(Set<RequestStatus> s) => items.where((r) => s.contains(r.status)).length;
            final isDoctor = user.role == UserRole.doctor;
            final newCount = isDoctor ? count({RequestStatus.medicalReview}) : count({RequestStatus.submitted});
            final inReview = isDoctor
                ? 0
                : count({RequestStatus.underReview, RequestStatus.pharmacyReview, RequestStatus.medicalReview});
            final needsInfo = count({RequestStatus.needsInfo});
            final done = isDoctor
                ? items.where((r) => r.status != RequestStatus.medicalReview).length
                : count({RequestStatus.approved, RequestStatus.rejected, RequestStatus.fulfilled, RequestStatus.cancelled});
            final actionable = items.where((r) => _requestActionable(user.role, r, dispensing)).take(5).toList();
            final pendingDonations = donations.where((d) => _donationActionable(user.role, d, dispensing)).length;

            return ListView(
              padding: const EdgeInsets.all(Space.screen),
              children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(l.homeGreeting(user.displayName.split(' ').first), style: context.text.headlineSmall),
                      Text(roleLabel(l, user.role), style: context.text.bodyMedium?.copyWith(color: context.colors.textSecondary)),
                    ]),
                  ),
                  IconButton(tooltip: l.settingsTitle, icon: const Icon(AppIcons.settings), onPressed: () => context.push('/settings')),
                ]),
                const SizedBox(height: Space.x4),
                if (isDoctor) ...[
                  InfoBanner(text: l.doctorScopeNote, tone: Tone.info, icon: AppIcons.doctor),
                  const SizedBox(height: Space.x4),
                ],
                if (!isDoctor && user.facilityId.isEmpty) ...[
                  InfoBanner(text: l.pendingBody, tone: Tone.warning, icon: AppIcons.building, title: l.adminFacility),
                  const SizedBox(height: Space.x4),
                ],
                StatTile(label: l.staffTotalAssigned, value: '${items.length}', icon: AppIcons.inbox),
                const SizedBox(height: Space.gap),
                GridView(
                  // Fixed tile height: tiles no longer grow with the screen width (tablets).
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: Space.gap,
                    crossAxisSpacing: Space.gap,
                    mainAxisExtent: 106,
                  ),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    StatTile(label: l.staffQueueNew, value: '$newCount', tone: Tone.info),
                    StatTile(label: l.staffQueueInReview, value: '$inReview', tone: Tone.primary),
                    StatTile(label: l.staffQueueNeedsInfo, value: '$needsInfo', tone: Tone.warning),
                    StatTile(label: l.staffQueueDone, value: '$done', tone: Tone.success),
                  ],
                ),
                if (user.role == UserRole.pharmacist) ...[
                  const SizedBox(height: Space.gap),
                  StatTile(label: l.staffDonations, value: '$pendingDonations', icon: AppIcons.packageCheck, tone: Tone.success),
                ],
                if (!isDoctor && user.facilityId.isNotEmpty) ...[
                  const SizedBox(height: Space.gap),
                  Row(children: [
                    if (user.role == UserRole.pharmacist) ...[
                      Expanded(
                        child: ActionTile(
                          icon: AppIcons.scan,
                          title: l.handoverScanTitle,
                          subtitle: l.handoverScanSub,
                          emphasized: true,
                          onTap: () => context.push('/handover/scan'),
                        ),
                      ),
                      const SizedBox(width: Space.gap),
                    ],
                    Expanded(
                      child: ActionTile(
                        icon: AppIcons.hourglass,
                        title: l.expiringTitle,
                        subtitle: l.expiringSub,
                        onTap: () => context.push('/expiring'),
                      ),
                    ),
                    if (user.role == UserRole.charity) ...[
                      const SizedBox(width: Space.gap),
                      Expanded(
                        child: ActionTile(
                          icon: AppIcons.target,
                          title: l.campaignsTitle,
                          subtitle: l.campaignsStaffSub,
                          onTap: () => context.push('/campaigns'),
                        ),
                      ),
                    ],
                  ]),
                  const SizedBox(height: Space.gap),
                  Row(children: [
                    Expanded(
                      child: ActionTile(
                        icon: AppIcons.package,
                        title: l.invScreenTitle,
                        subtitle: l.invScreenSub,
                        onTap: () => context.push('/facility-stock'),
                      ),
                    ),
                    const SizedBox(width: Space.gap),
                    Expanded(
                      child: ActionTile(
                        icon: AppIcons.listChecks,
                        title: l.staffReportTitle,
                        subtitle: l.staffReportSub,
                        onTap: () => context.push('/facility-report'),
                      ),
                    ),
                  ]),
                ],
                const SizedBox(height: Space.section),
                SectionHeader(title: l.navTasks, action: l.commonSeeAll, onAction: () => onOpenTab(1)),
                if (actionable.isEmpty)
                  EmptyState(icon: AppIcons.success, title: l.staffNoTasks, body: l.staffNoTasksBody)
                else
                  for (final r in actionable) ...[
                    RequestCard(request: r, onTap: () => context.push('/review/request/${r.id}')),
                    const SizedBox(height: Space.gap),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class StaffTasksScreen extends ConsumerWidget {
  const StaffTasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final user = ref.watch(currentUserProvider).value!;
    final dispensing = ref.watch(platformSettingsProvider).value?.dispensingEnabled ?? false;
    final isPharmacist = user.role == UserRole.pharmacist;

    final requestsView = AsyncView(
      value: ref.watch(staffRequestsProvider),
      onRetry: () => ref.invalidate(staffRequestsProvider),
      data: (items) {
        final open = items.where((r) => _requestActionable(user.role, r, dispensing)).toList();
        if (open.isEmpty) return EmptyState(icon: AppIcons.success, title: l.staffNoTasks, body: l.staffNoTasksBody);
        return ListView.separated(
          padding: const EdgeInsets.all(Space.screen),
          itemCount: open.length,
          separatorBuilder: (_, _) => const SizedBox(height: Space.gap),
          itemBuilder: (_, i) => RequestCard(request: open[i], onTap: () => context.push('/review/request/${open[i].id}')),
        );
      },
    );

    if (!isPharmacist) {
      return Scaffold(appBar: AppBar(title: Text(l.staffRequests), automaticallyImplyLeading: false), body: requestsView);
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.navTasks),
          automaticallyImplyLeading: false,
          bottom: TabBar(tabs: [Tab(text: l.staffRequests), Tab(text: l.staffDonations)]),
        ),
        body: TabBarView(children: [
          requestsView,
          AsyncView(
            value: ref.watch(staffDonationsProvider),
            onRetry: () => ref.invalidate(staffDonationsProvider),
            data: (items) {
              final open = items.where((d) => _donationActionable(user.role, d, dispensing)).toList();
              if (open.isEmpty) return EmptyState(icon: AppIcons.success, title: l.staffNoTasks, body: l.staffNoTasksBody);
              return ListView.separated(
                padding: const EdgeInsets.all(Space.screen),
                itemCount: open.length,
                separatorBuilder: (_, _) => const SizedBox(height: Space.gap),
                itemBuilder: (_, i) => DonationCard(donation: open[i], onTap: () => context.push('/review/donation/${open[i].id}')),
              );
            },
          ),
        ]),
      ),
    );
  }
}

class StaffHistoryScreen extends ConsumerWidget {
  const StaffHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final user = ref.watch(currentUserProvider).value!;
    final dispensing = ref.watch(platformSettingsProvider).value?.dispensingEnabled ?? false;
    final requests = ref.watch(staffRequestsProvider).value ?? const [];
    final donations = ref.watch(staffDonationsProvider).value ?? const [];
    final closedRequests = requests.where((r) => !_requestActionable(user.role, r, dispensing)).toList();
    final closedDonations = donations.where((d) => !_donationActionable(user.role, d, dispensing)).toList();

    final loading = ref.watch(staffRequestsProvider).isLoading;
    return Scaffold(
      appBar: AppBar(title: Text(l.navHistory), automaticallyImplyLeading: false),
      body: loading
          ? const SkeletonList()
          : closedRequests.isEmpty && closedDonations.isEmpty
              ? EmptyState(icon: AppIcons.history, title: l.staffHistoryEmpty, body: l.staffNoTasksBody)
              : ListView(
                  padding: const EdgeInsets.all(Space.screen),
                  children: [
                    for (final r in closedRequests) ...[
                      RequestCard(request: r, onTap: () => context.push('/review/request/${r.id}')),
                      const SizedBox(height: Space.gap),
                    ],
                    for (final d in closedDonations) ...[
                      DonationCard(donation: d, onTap: () => context.push('/review/donation/${d.id}')),
                      const SizedBox(height: Space.gap),
                    ],
                  ],
                ),
    );
  }
}
