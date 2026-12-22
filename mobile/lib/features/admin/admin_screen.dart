import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/models.dart';
import '../../domain/enums.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/feedback.dart';
import '../../ui/widgets/states.dart';

final _pendingProvider = StreamProvider.autoDispose<List<AppUser>>((ref) => ref.watch(adminRepoProvider).pendingAccounts());
final _countsProvider = FutureProvider.autoDispose<Map<String, int>>((ref) => ref.watch(adminRepoProvider).counts());
final _medicalQueueProvider = StreamProvider.autoDispose<List<MedRequest>>(
  (ref) => ref.watch(requestRepoProvider).byStatus(RequestStatus.medicalReview),
);
final _appealsProvider = StreamProvider.autoDispose<List<MedRequest>>(
  (ref) => ref.watch(requestRepoProvider).byStatus(RequestStatus.appealed),
);
final _doctorsProvider = StreamProvider.autoDispose<List<AppUser>>((ref) => ref.watch(adminRepoProvider).activeDoctors());
final _pendingFacilitiesProvider = StreamProvider.autoDispose<List<Facility>>(
  (ref) => ref.watch(facilityRepoProvider).pending(),
);
final _approvedFacilitiesProvider = StreamProvider.autoDispose<List<Facility>>(
  (ref) => ref.watch(facilityRepoProvider).approved(),
);

/// Lightweight admin view for quick follow-up on mobile. The full admin
/// dashboard (users, facilities, reports, audit log, settings) is web-based.
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key, this.embedded = false});
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final counts = ref.watch(_countsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.adminTitle), automaticallyImplyLeading: !embedded),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(_countsProvider),
        child: ListView(
          padding: const EdgeInsets.all(Space.screen),
          children: [
            ActionTile(
              icon: AppIcons.menu,
              title: l.adminManageTitle,
              subtitle: l.adminManageHint,
              emphasized: true,
              onTap: () => context.push('/admin/manage'),
            ),
            const SizedBox(height: Space.x4),
            counts.when(
              loading: () => const Skeleton(height: 80, radius: Radii.card),
              error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(_countsProvider)),
              data: (c) => Row(children: [
                Expanded(child: StatTile(label: l.adminStatUsers, value: '${c['users']}')),
                const SizedBox(width: Space.gap),
                Expanded(child: StatTile(label: l.adminStatOpenRequests, value: '${c['openRequests']}', tone: Tone.warning)),
                const SizedBox(width: Space.gap),
                Expanded(child: StatTile(label: l.adminStatDonations, value: '${c['donations']}', tone: Tone.success)),
              ]),
            ),
            const SizedBox(height: Space.section),
            SectionHeader(title: l.adminPendingAccounts),
            AsyncView(
              value: ref.watch(_pendingProvider),
              loading: const SkeletonList(count: 2, padding: EdgeInsets.zero),
              data: (users) => users.isEmpty
                  ? InfoBanner(text: l.adminNoPending, tone: Tone.success, icon: AppIcons.success)
                  : Column(children: [
                      for (final u in users) ...[_PendingUserCard(user: u), const SizedBox(height: Space.gap)],
                    ]),
            ),
            const SizedBox(height: Space.section),
            SectionHeader(title: l.adminPendingFacilities),
            AsyncView(
              value: ref.watch(_pendingFacilitiesProvider),
              loading: const SkeletonList(count: 1, padding: EdgeInsets.zero),
              data: (fs) => fs.isEmpty
                  ? InfoBanner(text: l.adminNoPending, tone: Tone.success, icon: AppIcons.success)
                  : Column(children: [
                      for (final f in fs) ...[
                        AppCard(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            FacilityCard(facility: f),
                            const SizedBox(height: Space.x3),
                            Row(children: [
                              Expanded(
                                child: PrimaryButton(
                                  label: l.adminActivate,
                                  onPressed: () => _setFacility(context, ref, f, 'approved'),
                                ),
                              ),
                              const SizedBox(width: Space.gap),
                              Expanded(
                                child: SecondaryButton(
                                  label: l.adminRejectAccount,
                                  color: context.colors.error,
                                  onPressed: () => _setFacility(context, ref, f, 'rejected'),
                                ),
                              ),
                            ]),
                          ]),
                        ),
                        const SizedBox(height: Space.gap),
                      ],
                    ]),
            ),
            const SizedBox(height: Space.section),
            SectionHeader(title: l.adminAwaitingDoctor),
            AsyncView(
              value: ref.watch(_medicalQueueProvider),
              loading: const SkeletonList(count: 1, padding: EdgeInsets.zero),
              data: (items) {
                final unassigned = items.where((r) => r.assignedDoctorId.isEmpty).toList();
                return unassigned.isEmpty
                    ? InfoBanner(text: l.staffNoTasks, tone: Tone.neutral, icon: AppIcons.success)
                    : Column(children: [
                        for (final r in unassigned) ...[
                          RequestCard(request: r, onTap: () => _assignDoctor(context, ref, r)),
                          const SizedBox(height: Space.gap),
                        ],
                      ]);
              },
            ),
            const SizedBox(height: Space.section),
            SectionHeader(title: l.adminAppeals),
            AsyncView(
              value: ref.watch(_appealsProvider),
              loading: const SkeletonList(count: 1, padding: EdgeInsets.zero),
              data: (items) => items.isEmpty
                  ? InfoBanner(text: l.staffNoTasks, tone: Tone.neutral, icon: AppIcons.success)
                  : Column(children: [
                      for (final r in items) ...[
                        RequestCard(request: r, onTap: () => context.push('/review/request/${r.id}')),
                        const SizedBox(height: Space.gap),
                      ],
                    ]),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _setFacility(BuildContext context, WidgetRef ref, Facility f, String status) async {
    final l = context.l10n;
    if (!await confirmDialog(context, title: status == 'approved' ? l.adminActivate : l.adminRejectAccount,
        body: f.name, destructive: status != 'approved')) {
      return;
    }
    final admin = ref.read(currentUserProvider).value!;
    try {
      await ref.read(facilityRepoProvider).setStatus(adminId: admin.id, f: f, status: status);
      if (context.mounted) showToast(context, l.actionDone);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _assignDoctor(BuildContext context, WidgetRef ref, MedRequest r) async {
    final l = context.l10n;
    final doctor = await showModalBottomSheet<AppUser>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) => AsyncView(
          value: ref.watch(_doctorsProvider),
          data: (docs) => ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(Space.x4, 0, Space.x4, Space.x5),
            children: [
              Text(l.adminChooseDoctor, style: ctx.text.titleLarge),
              const SizedBox(height: Space.x3),
              if (docs.isEmpty) Text(l.staffNoTasks, style: ctx.text.bodySmall),
              for (final d in docs)
                ListTile(
                  leading: const Icon(AppIcons.doctor),
                  title: Text(d.displayName),
                  subtitle: Text(d.governorate),
                  onTap: () => Navigator.pop(ctx, d),
                ),
            ],
          ),
        ),
      ),
    );
    if (doctor == null || !context.mounted) return;
    try {
      await ref.read(requestRepoProvider).assignDoctor(request: r, doctorId: doctor.id);
      if (context.mounted) showToast(context, l.actionDone);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}

class _PendingUserCard extends ConsumerWidget {
  const _PendingUserCard({required this.user});
  final AppUser user;

  Future<void> _set(BuildContext context, WidgetRef ref, AccountStatus status) async {
    final l = context.l10n;
    final admin = ref.read(currentUserProvider).value!;
    String? facilityId;
    String? reason;
    if (status == AccountStatus.active && (user.role == UserRole.pharmacist || user.role == UserRole.charity)) {
      facilityId = await showModalBottomSheet<String>(
        context: context,
        useSafeArea: true,
        builder: (ctx) => Consumer(
          builder: (ctx, ref, _) => AsyncView(
            value: ref.watch(_approvedFacilitiesProvider),
            data: (fs) => ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(Space.x4, 0, Space.x4, Space.x5),
              children: [
                Text(l.adminFacility, style: ctx.text.titleLarge),
                const SizedBox(height: Space.x3),
                for (final f in fs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.x2),
                    child: FacilityCard(facility: f, onTap: () => Navigator.pop(ctx, f.id)),
                  ),
              ],
            ),
          ),
        ),
      );
      if (facilityId == null) return;
    } else if (status != AccountStatus.active) {
      if (!context.mounted) return;
      reason = await textInputSheet(context, title: l.adminRejectAccount, hint: l.actionReasonHint, submitLabel: l.commonConfirm, destructive: true);
      if (reason == null) return;
    } else if (!context.mounted || !await confirmDialog(context, title: l.adminActivate)) {
      return;
    }
    try {
      await ref.read(adminRepoProvider).setAccountStatus(
            adminId: admin.id,
            target: user,
            status: status,
            facilityId: facilityId,
            reason: reason,
          );
      if (context.mounted) showToast(context, l.actionDone);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const IconTile(icon: AppIcons.user, tone: Tone.warning),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(user.displayName, style: context.text.titleMedium),
              Text('${roleLabel(l, user.role)} • ${user.governorate}', style: context.text.bodySmall),
              Text(formatDate(context, user.createdAt), style: context.text.bodySmall),
            ]),
          ),
        ]),
        const SizedBox(height: Space.x3),
        Row(children: [
          Expanded(child: PrimaryButton(label: l.adminActivate, onPressed: () => _set(context, ref, AccountStatus.active))),
          const SizedBox(width: Space.gap),
          Expanded(
            child: SecondaryButton(
              label: l.adminRejectAccount,
              color: context.colors.error,
              onPressed: () => _set(context, ref, AccountStatus.rejected),
            ),
          ),
        ]),
      ]),
    );
  }
}
