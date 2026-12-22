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
import '../../ui/widgets/states.dart';

final _myProfessionalProvider = StreamProvider.autoDispose<ProfessionalProfile?>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(null);
  return ref.watch(userRepoProvider).watchProfessional(uid);
});

final _myFacilitiesProvider = StreamProvider.autoDispose<List<Facility>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(facilityRepoProvider).mine(uid);
});

enum _StepState { done, current, todo }

/// Professional account awaiting admin approval: shows the activation steps
/// (account → professional details → facility → admin review) and where the
/// user stands.
class PendingScreen extends ConsumerWidget {
  const PendingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final role = ref.watch(currentUserProvider).value?.role;
    final needsFacility = role == UserRole.pharmacist || role == UserRole.charity;
    final hasProfile = ref.watch(_myProfessionalProvider).value != null;
    final hasFacility = (ref.watch(_myFacilitiesProvider).value ?? const []).isNotEmpty;

    final profileState = hasProfile ? _StepState.done : _StepState.current;
    final facilityState = hasFacility
        ? _StepState.done
        : (hasProfile ? _StepState.current : _StepState.todo);
    final readyForReview = hasProfile && (!needsFacility || hasFacility);

    return Scaffold(
      appBar: AppBar(actions: [
        IconButton(tooltip: l.settingsTitle, icon: const Icon(AppIcons.settings), onPressed: () => context.push('/settings')),
      ]),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Space.screen),
          children: [
            HeroBanner(icon: AppIcons.pending, title: l.pendingTitle, body: l.pendingBody),
            const SizedBox(height: Space.section),
            SectionHeader(title: l.pendingStepsTitle),
            _StepTile(
              number: 1,
              state: _StepState.done,
              title: l.pendingStepAccount,
              desc: l.pendingStepAccountDesc,
            ),
            _StepTile(
              number: 2,
              state: profileState,
              title: l.pendingStepProfile,
              desc: l.pendingStepProfileDesc,
              action: hasProfile ? l.pendingStepEdit : l.pendingStepStart,
              onTap: () => context.push('/professional'),
            ),
            if (needsFacility)
              _StepTile(
                number: 3,
                state: facilityState,
                title: l.pendingStepFacility,
                desc: l.pendingStepFacilityDesc,
                action: hasFacility ? null : l.pendingStepStart,
                onTap: hasFacility ? null : () => context.push('/facility/register'),
              ),
            _StepTile(
              number: needsFacility ? 4 : 3,
              state: readyForReview ? _StepState.current : _StepState.todo,
              title: l.pendingStepReview,
              desc: l.pendingStepReviewDesc,
              badge: readyForReview ? l.pendingStepWaiting : null,
              last: true,
            ),
            const SizedBox(height: Space.x4),
            Center(
              child: TextButton.icon(
                onPressed: () => ref.read(authRepoProvider).signOut(),
                icon: Icon(AppIcons.logout, size: IconSizes.m, color: c.textSecondary),
                label: Text(l.authLogout, style: TextStyle(color: c.textSecondary)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.number,
    required this.state,
    required this.title,
    required this.desc,
    this.action,
    this.onTap,
    this.badge,
    this.last = false,
  });

  final int number;
  final _StepState state;
  final String title;
  final String desc;
  final String? action;
  final VoidCallback? onTap;
  final String? badge;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = context.l10n;
    final done = state == _StepState.done;
    final current = state == _StepState.current;

    final dot = Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: done || current
            ? LinearGradient(colors: [c.primaryLight, c.primary])
            : null,
        color: done || current ? null : c.surfaceMuted,
        border: done || current ? null : Border.all(color: c.border, width: 1.5),
      ),
      child: done
          ? Icon(AppIcons.check, size: IconSizes.m, color: c.onPrimary)
          : Text(
              '$number',
              style: context.text.titleSmall?.copyWith(color: current ? c.onPrimary : c.textSecondary),
            ),
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(children: [
            dot,
            if (!last)
              Expanded(
                child: Container(
                  width: 2,
                  margin: const EdgeInsets.symmetric(vertical: Space.x1),
                  decoration: BoxDecoration(
                    color: done ? c.primary : c.border,
                    borderRadius: BorderRadius.circular(Radii.pill),
                  ),
                ),
              ),
          ]),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : Space.x3),
              child: AppCard(
                onTap: onTap,
                color: current ? c.primarySoft : null,
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: context.text.titleMedium),
                      const SizedBox(height: 2),
                      Text(desc, style: context.text.bodySmall),
                    ]),
                  ),
                  const SizedBox(width: Space.x2),
                  if (done && action == null)
                    StatusBadge(label: l.pendingStepDone, tone: Tone.success, icon: AppIcons.success)
                  else if (badge != null)
                    StatusBadge(label: badge!, tone: Tone.warning, icon: AppIcons.pending)
                  else if (action != null)
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(action!, style: context.text.labelMedium?.copyWith(color: c.primary)),
                      Icon(AppIcons.forward(context), size: IconSizes.m, color: c.primary),
                    ]),
                ]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SuspendedScreen extends ConsumerWidget {
  const SuspendedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Space.screen),
          children: [
            const SizedBox(height: Space.x10),
            EmptyState(icon: AppIcons.lock, title: l.suspendedTitle, body: l.suspendedBody),
            SecondaryButton(label: l.feedbackTitle, icon: AppIcons.message, onPressed: () => context.push('/feedback')),
            const SizedBox(height: Space.gap),
            SecondaryButton(label: l.infoContact, icon: AppIcons.phone, onPressed: () => context.push('/contact')),
            const SizedBox(height: Space.gap),
            TextButton(onPressed: () => ref.read(authRepoProvider).signOut(), child: Text(l.authLogout)),
          ],
        ),
      ),
    );
  }
}
