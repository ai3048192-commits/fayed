import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/models.dart';
import '../../data/repositories/donation_repository.dart';
import '../../data/repositories/request_repository.dart';
import '../../domain/enums.dart';
import '../../domain/risk.dart';
import '../../domain/workflow.dart';
import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/feedback.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/media.dart';
import '../../ui/widgets/states.dart';
import '../donations/donation_screens.dart' show donationProvider, facilityByIdProvider;
import '../requests/request_screens.dart' show requestProvider, requestEventsProvider;
import 'stock_panel.dart';

final _contactProvider = StreamProvider.autoDispose.family<RequestContact?, String>(
  (ref, id) => ref.watch(requestRepoProvider).contact(id).handleError((_) {}),
);
final _notesProvider = StreamProvider.autoDispose.family<List<ReviewNote>, String>(
  (ref, id) => ref.watch(requestRepoProvider).notes(id),
);
final _riskProvider = FutureProvider.autoDispose.family<List<RiskSignal>, String>((ref, id) async {
  final u = ref.watch(currentUserProvider).value!;
  final r = await ref.watch(requestProvider(id).future);
  if (r == null) return const [];
  return ref.read(requestRepoProvider).riskSignals(r, role: u.role, facilityId: u.facilityId);
});

String _actionLabel(AppLocalizations l, UserRole role, RequestStatus to) => switch (to) {
      RequestStatus.underReview => l.actionStartReview,
      RequestStatus.needsInfo => l.actionRequestInfo,
      RequestStatus.medicalReview => l.actionSendToDoctor,
      RequestStatus.pharmacyReview => role == UserRole.doctor ? l.actionApproveMedical : l.actionSendToPharmacy,
      RequestStatus.approved => l.actionApprove,
      RequestStatus.rejected => l.actionReject,
      RequestStatus.fulfilled => l.actionFulfil,
      _ => requestStatusLabel(l, to),
    };

/// Review screen for pharmacists, doctors, charities and admins.
class ReviewRequestScreen extends ConsumerStatefulWidget {
  const ReviewRequestScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<ReviewRequestScreen> createState() => _ReviewRequestScreenState();
}

class _ReviewRequestScreenState extends ConsumerState<ReviewRequestScreen> {
  bool _busy = false;

  Future<void> _transition(MedRequest r, RequestStatus to) async {
    final l = context.l10n;
    final user = ref.read(currentUserProvider).value!;
    String? reason;
    String? info;
    if (Workflow.requestNeedsReason(to)) {
      reason = await textInputSheet(context,
          title: l.actionReject, hint: l.actionReasonHint, submitLabel: l.actionReject, destructive: true);
      if (reason == null) return;
    } else if (Workflow.requestNeedsInfoText(to)) {
      info = await textInputSheet(context, title: l.actionRequestInfo, hint: l.actionInfoHint, submitLabel: l.commonSubmit);
      if (info == null) return;
    } else if (!await confirmDialog(context, title: _actionLabel(l, user.role, to))) {
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(requestRepoProvider).transition(request: r, to: to, reason: reason, infoRequest: info);
      if (mounted) showToast(context, l.actionDone);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final user = ref.watch(currentUserProvider).value!;
    final dispensing = ref.watch(platformSettingsProvider).value?.dispensingEnabled ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.reviewRequest),
        actions: [RequestBanButton(refType: 'request', refId: widget.id)],
      ),
      body: AsyncView(
        value: ref.watch(requestProvider(widget.id)),
        onRetry: () => ref.invalidate(requestProvider(widget.id)),
        data: (r) {
          if (r == null) return EmptyState(icon: AppIcons.lock, title: l.errorPermission, body: '');
          final targets = Workflow.requestTargets(user.role, r.status, dispensingEnabled: dispensing).toList()
            ..sort((a, b) => _order(a).compareTo(_order(b)));
          final facility = ref.watch(facilityByIdProvider(r.facilityId)).value;
          // Doctors never load the beneficiary contact (rules also deny it).
          final contact = user.role == UserRole.doctor ? null : ref.watch(_contactProvider(r.id)).value;
          final events = ref.watch(requestEventsProvider(r.id)).value ?? const [];

          return ListView(
            padding: const EdgeInsets.all(Space.screen),
            children: [
              Row(children: [
                Expanded(child: Text(r.medicineName, style: context.text.headlineSmall)),
                StatusBadge(label: requestStatusLabel(l, r.status), tone: requestStatusTone(r.status)),
              ]),
              Text(formatDate(context, r.createdAt), style: context.text.bodySmall),
              const SizedBox(height: Space.x4),
              if (user.role == UserRole.doctor) ...[
                InfoBanner(text: l.doctorScopeNote, icon: AppIcons.doctor),
                const SizedBox(height: Space.x4),
              ],
              _RiskPanel(request: r),
              const SizedBox(height: Space.x4),
              AppCard(
                child: Column(children: [
                  InfoRow(label: l.activeIngredient, value: r.activeIngredient, icon: AppIcons.pill),
                  InfoRow(label: l.strength, value: r.strength),
                  InfoRow(label: l.dosageForm, value: dosageFormLabel(l, r.dosageForm)),
                  InfoRow(label: l.quantity, value: '${r.quantity}'),
                  InfoRow(label: l.requiresPrescription, value: r.requiresPrescription ? l.commonYes : l.commonNo),
                  InfoRow(label: l.requestForSomeoneElse, value: r.forSomeoneElse ? l.commonYes : l.commonNo),
                  InfoRow(label: l.notes, value: r.notes),
                  InfoRow(label: l.infoResponse, value: r.infoResponse),
                  InfoRow(label: l.appealReason, value: r.appealReason),
                  InfoRow(label: l.governorate, value: r.governorate, icon: AppIcons.mapPin),
                  InfoRow(label: l.adminFacility, value: facility?.name ?? ''),
                ]),
              ),
              if (contact != null) ...[
                const SizedBox(height: Space.x4),
                AppCard(
                  child: Column(children: [
                    InfoRow(label: l.contactName, value: contact.fullName, icon: AppIcons.user),
                    InfoRow(label: l.profilePhone, value: contact.phone, icon: AppIcons.phone),
                    InfoRow(label: l.contactAddress, value: contact.address),
                    InfoRow(label: l.patientName, value: contact.patientName),
                    InfoRow(label: l.relation, value: contact.relation),
                  ]),
                ),
              ],
              const SizedBox(height: Space.section),
              SectionHeader(title: l.reviewDocuments),
              if (r.prescriptionFiles == 0)
                Text(l.reviewNoDocuments, style: context.text.bodySmall)
              else
                Wrap(spacing: Space.x3, runSpacing: Space.x3, children: [
                  for (var i = 0; i < r.prescriptionFiles; i++) SecureFileTile(path: RequestRepository.prescriptionPath(r, i)),
                ]),
              if (showStockPanel(user.role, r.status)) ...[
                const SizedBox(height: Space.section),
                StockPanel(request: r),
              ],
              const SizedBox(height: Space.section),
              _NotesPanel(requestId: r.id),
              const SizedBox(height: Space.section),
              SectionHeader(title: l.requestTimeline),
              Timeline(events: events),
              if (r.status == RequestStatus.approved && !dispensing) ...[
                const SizedBox(height: Space.x4),
                InfoBanner(text: l.dispensingDisabled, tone: Tone.warning, icon: AppIcons.lock),
              ],
              if (targets.isNotEmpty) ...[
                const SizedBox(height: Space.section),
                InfoBanner(text: l.riskAutoNote, tone: Tone.neutral, icon: AppIcons.shieldCheck),
                const SizedBox(height: Space.x4),
                for (final t in targets) ...[
                  // Pharmacists hand over only by scanning the beneficiary's QR receipt.
                  if (t == RequestStatus.fulfilled && user.role == UserRole.pharmacist)
                    PrimaryButton(
                      label: l.handoverScanTitle,
                      icon: AppIcons.scan,
                      onPressed: () => context.push('/handover/scan'),
                    )
                  else
                  t == RequestStatus.rejected
                      ? SecondaryButton(
                          label: _actionLabel(l, user.role, t),
                          icon: AppIcons.error,
                          color: context.colors.error,
                          onPressed: _busy ? null : () => _transition(r, t),
                        )
                      : t == RequestStatus.needsInfo
                          ? SecondaryButton(
                              label: _actionLabel(l, user.role, t),
                              icon: AppIcons.alert,
                              onPressed: _busy ? null : () => _transition(r, t),
                            )
                          : PrimaryButton(
                              label: _actionLabel(l, user.role, t),
                              loading: _busy,
                              onPressed: () => _transition(r, t),
                            ),
                  const SizedBox(height: Space.gap),
                ],
              ],
            ],
          );
        },
      ),
    );
  }

  int _order(RequestStatus s) => switch (s) {
        RequestStatus.approved || RequestStatus.pharmacyReview || RequestStatus.underReview || RequestStatus.fulfilled => 0,
        RequestStatus.medicalReview => 1,
        RequestStatus.needsInfo => 2,
        RequestStatus.rejected => 3,
        _ => 4,
      };
}

class _RiskPanel extends ConsumerWidget {
  const _RiskPanel({required this.request});
  final MedRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final risk = ref.watch(_riskProvider(request.id));
    return risk.when(
      loading: () => const Skeleton(height: 56, radius: Radii.card),
      error: (_, _) => const SizedBox.shrink(),
      data: (signals) => signals.isEmpty
          ? InfoBanner(text: l.riskNone, tone: Tone.success, icon: AppIcons.shieldCheck)
          : InfoBanner(
              title: l.reviewRiskFlags,
              text: signals.map((s) => '• ${riskLabel(l, s)}').join('\n'),
              tone: Tone.warning,
              icon: AppIcons.alert,
            ),
    );
  }
}

class _NotesPanel extends ConsumerStatefulWidget {
  const _NotesPanel({required this.requestId});
  final String requestId;

  @override
  ConsumerState<_NotesPanel> createState() => _NotesPanelState();
}

class _NotesPanelState extends ConsumerState<_NotesPanel> {
  final _c = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final user = ref.read(currentUserProvider).value!;
    if (_c.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      await ref.read(requestRepoProvider).addNote(requestId: widget.requestId, uid: user.id, role: user.role, text: _c.text);
      _c.clear();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final notes = ref.watch(_notesProvider(widget.requestId)).value ?? const [];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader(title: l.reviewInternalNotes),
      for (final n in notes)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.x2),
          child: AppCard(
            color: context.colors.surfaceMuted,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(n.text, style: context.text.bodyMedium),
              Text('${roleLabelFromName(l, n.authorRole)} • ${formatDate(context, n.at)}', style: context.text.bodySmall),
            ]),
          ),
        ),
      AppTextField(label: l.reviewAddNote, hint: l.reviewNoteHint, controller: _c, maxLines: 3, maxLength: 2000),
      const SizedBox(height: Space.x2),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: SizedBox(width: 160, child: SecondaryButton(label: l.reviewAddNote, icon: AppIcons.add, onPressed: _busy ? null : _add)),
      ),
    ]);
  }
}

// ---------------------------------------------------------- donation review
class ReviewDonationScreen extends ConsumerStatefulWidget {
  const ReviewDonationScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<ReviewDonationScreen> createState() => _ReviewDonationScreenState();
}

class _ReviewDonationScreenState extends ConsumerState<ReviewDonationScreen> {
  final _batch = TextEditingController();
  final Map<String, bool> _checks = {'expiryOk': false, 'packagingOk': false, 'storageOk': false, 'notRestricted': false};
  bool _busy = false;

  @override
  void dispose() {
    _batch.dispose();
    super.dispose();
  }

  String _label(AppLocalizations l, DonationStatus to) => switch (to) {
        DonationStatus.underReview => l.actionStartReview,
        DonationStatus.accepted => l.actionAccept,
        DonationStatus.received => l.actionMarkReceived,
        DonationStatus.available => l.actionMakeAvailable,
        DonationStatus.withdrawnByFacility => l.actionUnlist,
        DonationStatus.dispensed => l.actionFulfil,
        DonationStatus.rejected => l.actionReject,
        _ => donationStatusLabel(l, to),
      };

  Future<void> _transition(Donation d, DonationStatus to, Facility? facility) async {
    final l = context.l10n;
    String? reason;
    if (to == DonationStatus.rejected) {
      reason = await textInputSheet(context, title: l.actionReject, hint: l.actionReasonHint, submitLabel: l.actionReject, destructive: true);
      if (reason == null) return;
    } else if (to == DonationStatus.accepted && _checks.values.any((v) => !v)) {
      showToast(context, l.checksRequired, error: true);
      return;
    } else if (!await confirmDialog(context, title: _label(l, to))) {
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(donationRepoProvider).transition(
            donation: d,
            to: to,
            reason: reason,
            checks: to == DonationStatus.accepted ? Map.of(_checks) : null,
            batchNumber: to == DonationStatus.accepted ? _batch.text : null,
          );
      if (mounted) showToast(context, l.actionDone);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final user = ref.watch(currentUserProvider).value!;
    final dispensing = ref.watch(platformSettingsProvider).value?.dispensingEnabled ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.reviewDonation),
        actions: [RequestBanButton(refType: 'donation', refId: widget.id)],
      ),
      body: AsyncView(
        value: ref.watch(donationProvider(widget.id)),
        onRetry: () => ref.invalidate(donationProvider(widget.id)),
        data: (d) {
          if (d == null) return EmptyState(icon: AppIcons.lock, title: l.errorPermission, body: '');
          final facility = ref.watch(facilityByIdProvider(d.dropoffFacilityId)).value;
          final targets = Workflow.donationTargets(user.role, d.status, dispensingEnabled: dispensing).toList();
          return ListView(
            padding: const EdgeInsets.all(Space.screen),
            children: [
              Row(children: [
                Expanded(child: Text(d.medicineName, style: context.text.headlineSmall)),
                StatusBadge(label: donationStatusLabel(l, d.status), tone: donationStatusTone(d.status)),
              ]),
              const SizedBox(height: Space.x4),
              AppCard(
                child: Column(children: [
                  InfoRow(label: l.activeIngredient, value: d.activeIngredient, icon: AppIcons.pill),
                  InfoRow(label: l.strength, value: d.strength),
                  InfoRow(label: l.dosageForm, value: dosageFormLabel(l, d.dosageForm)),
                  InfoRow(label: l.quantity, value: '${d.quantity}'),
                  InfoRow(label: l.category, value: d.category),
                  InfoRow(label: l.expiry, value: d.expiryLabel, icon: AppIcons.calendar),
                  InfoRow(label: l.storageNote, value: d.storageNote),
                  InfoRow(label: l.batchNumber, value: d.batchNumber),
                  InfoRow(label: l.rejectionReason, value: d.rejectionReason),
                ]),
              ),
              const SizedBox(height: Space.x4),
              SectionHeader(title: l.donateStepPhotos),
              Wrap(spacing: Space.x3, runSpacing: Space.x3, children: [
                for (var i = 0; i < d.photoCount; i++) SecureFileTile(path: DonationRepository.photoPath(d, i)),
              ]),
              if (targets.contains(DonationStatus.accepted)) ...[
                const SizedBox(height: Space.section),
                SectionHeader(title: l.checksTitle),
                for (final (key, label) in [
                  ('expiryOk', l.checkExpiry),
                  ('packagingOk', l.checkPackaging),
                  ('storageOk', l.checkStorage),
                  ('notRestricted', l.checkNotRestricted),
                ])
                  CheckboxListTile(
                    value: _checks[key],
                    onChanged: (v) => setState(() => _checks[key] = v ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    title: Text(label, style: context.text.bodyMedium),
                  ),
                AppTextField(label: l.batchNumber, controller: _batch, maxLength: 40, optional: true, optionalLabel: l.commonOptional),
              ],
              if (targets.isNotEmpty) ...[
                const SizedBox(height: Space.section),
                for (final t in targets) ...[
                  t == DonationStatus.rejected || t == DonationStatus.withdrawnByFacility
                      ? SecondaryButton(
                          label: _label(l, t),
                          icon: AppIcons.error,
                          color: context.colors.error,
                          onPressed: _busy ? null : () => _transition(d, t, facility),
                        )
                      : PrimaryButton(label: _label(l, t), loading: _busy, onPressed: () => _transition(d, t, facility)),
                  const SizedBox(height: Space.gap),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Doctor / pharmacist / charity: ask the admin to ban the user behind this
/// request or donation. Once the admin approves, the account is suspended and
/// its email can never register again.
class RequestBanButton extends ConsumerWidget {
  const RequestBanButton({super.key, required this.refType, required this.refId});
  final String refType;
  final String refId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final role = ref.watch(currentUserProvider).value?.role;
    if (role == null || !role.isStaff) return const SizedBox.shrink();
    return IconButton(
      tooltip: l.banRequestTitle,
      icon: Icon(AppIcons.ban, color: context.colors.error),
      onPressed: () async {
        final reason = await textInputSheet(
          context,
          title: l.banRequestTitle,
          hint: l.banRequestHint,
          submitLabel: l.banRequestSend,
          minLength: 10,
          destructive: true,
        );
        if (reason == null || !context.mounted) return;
        try {
          await ref.read(banRepoProvider).requestBan(refType: refType, refId: refId, reason: reason);
          if (context.mounted) showToast(context, l.banRequestSent);
        } catch (e) {
          if (context.mounted) showError(context, e);
        }
      },
    );
  }
}
