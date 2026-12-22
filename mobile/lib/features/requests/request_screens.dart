import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/models.dart';
import '../../data/repositories/request_repository.dart';
import '../../data/repositories/storage_repository.dart';
import '../../domain/enums.dart';
import '../../domain/validators.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/feedback.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/media.dart';
import '../../ui/widgets/states.dart';
import '../../ui/widgets/stepper.dart';
import '../auth/otp_screen.dart';
import '../donations/donation_screens.dart' show facilityByIdProvider;
import '../engagement/handover_screens.dart';

final _facilitiesProvider = StreamProvider.autoDispose.family<List<Facility>, String>(
  (ref, gov) => ref.watch(facilityRepoProvider).approved(governorate: gov),
);

/// Multi-step medicine request.
class NewRequestScreen extends ConsumerStatefulWidget {
  const NewRequestScreen({super.key, this.catalogItemId, this.initialName});
  final String? catalogItemId;
  final String? initialName;

  @override
  ConsumerState<NewRequestScreen> createState() => _NewRequestScreenState();
}

class _NewRequestScreenState extends ConsumerState<NewRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _ingredient = TextEditingController();
  final _strength = TextEditingController();
  final _notes = TextEditingController();
  final _contactName = TextEditingController();
  final _address = TextEditingController();
  final _patient = TextEditingController();
  final _relation = TextEditingController();
  int _step = 0;
  String _dosage = 'tablets';
  int _qty = 1;
  bool _rx = true;
  bool _forOther = false;
  List<UploadFile> _files = [];
  String _gov = '';
  String? _facilityId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final u = ref.read(currentUserProvider).value;
    _gov = u?.governorate.isNotEmpty == true ? u!.governorate : egyptGovernorates.first;
    _contactName.text = u?.displayName ?? '';
    _name.text = widget.initialName ?? '';
    final cid = widget.catalogItemId;
    if (cid != null) {
      ref.read(catalogRepoProvider).item(cid).first.then((item) {
        if (item == null || !mounted) return;
        setState(() {
          _name.text = item.medicineName;
          _ingredient.text = item.activeIngredient;
          _strength.text = item.strength;
          if (DosageForm.values.any((f) => f.name == item.dosageForm)) _dosage = item.dosageForm;
          _gov = item.governorate;
          _facilityId = item.facilityId;
        });
      });
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _ingredient, _strength, _notes, _contactName, _address, _patient, _relation]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _validate() {
    final l = context.l10n;
    switch (_step) {
      case 0:
        return _formKey.currentState!.validate();
      case 1:
        if (_rx && _files.isEmpty) {
          showToast(context, l.prescriptionRequired, error: true);
          return false;
        }
        return true;
      case 2:
        return _formKey.currentState!.validate();
      default:
        if (_facilityId == null) showToast(context, l.facilityChoose, error: true);
        return _facilityId != null;
    }
  }

  Future<void> _submit() async {
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;
    final phone = await ensureVerifiedPhone(context, ref);
    if (phone == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final id = await ref.read(requestRepoProvider).submit(
            uid: uid,
            verifiedPhone: phone,
            d: RequestDraft(
              medicineName: _name.text,
              activeIngredient: _ingredient.text,
              strength: _strength.text,
              dosageForm: _dosage,
              quantity: _qty,
              notes: _notes.text,
              governorate: _gov,
              facilityId: _facilityId!,
              catalogItemId: widget.catalogItemId ?? '',
              forSomeoneElse: _forOther,
              requiresPrescription: _rx,
              prescriptions: _files,
              contactName: _contactName.text,
              address: _address.text,
              patientName: _patient.text,
              relation: _relation.text,
            ),
          );
      if (!mounted) return;
      final l = context.l10n;
      await showSuccessSheet(context, title: l.requestSuccessTitle, body: l.requestSuccessBody);
      if (mounted) context.pushReplacement('/requests/$id');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final steps = [l.requestStepMedicine, l.requestStepPrescription, l.requestStepContact, l.requestStepFacility];
    return Scaffold(
      appBar: AppBar(title: Text(l.requestTitle)),
      body: Column(children: [
        StepHeader(steps: steps, current: _step),
        Expanded(
          child: Form(
            key: _formKey,
            child: AnimatedSwitcher(
              duration: Motion.of(context, Motion.base),
              child: KeyedSubtree(
                key: ValueKey(_step),
                child: ListView(
                  padding: const EdgeInsets.all(Space.screen),
                  children: switch (_step) {
                    0 => _medicine(context),
                    1 => _prescription(context),
                    2 => _contact(context),
                    _ => _facility(context),
                  },
                ),
              ),
            ),
          ),
        ),
        StepFooter(
          canBack: _step > 0,
          isLast: _step == steps.length - 1,
          busy: _busy,
          submitLabel: l.requestSubmit,
          nextEnabled: true,
          onBack: () => setState(() => _step--),
          onNext: () {
            if (!_validate()) return;
            if (_step == steps.length - 1) {
              _submit();
            } else {
              setState(() => _step++);
            }
          },
        ),
      ]),
    );
  }

  List<Widget> _medicine(BuildContext context) {
    final l = context.l10n;
    return [
      AppTextField(
        label: l.medicineName,
        hint: l.medicineNameHint,
        controller: _name,
        icon: AppIcons.pill,
        maxLength: 120,
        validator: (v) => Validators.lengthBetween(v ?? '', 2, 120) ? null : l.commonRequiredField,
      ),
      const SizedBox(height: Space.x4),
      AppTextField(label: l.activeIngredient, controller: _ingredient, maxLength: 120, optional: true, optionalLabel: l.commonOptional),
      const SizedBox(height: Space.x4),
      Row(children: [
        Expanded(child: AppTextField(label: l.strength, hint: l.strengthHint, controller: _strength, maxLength: 40, optional: true, optionalLabel: l.commonOptional)),
        const SizedBox(width: Space.gap),
        Expanded(
          child: AppDropdown<String>(
            label: l.dosageForm,
            items: DosageForm.values.map((f) => f.name).toList(),
            value: _dosage,
            itemLabel: (k) => dosageFormLabel(l, k),
            onChanged: (v) => setState(() => _dosage = v ?? _dosage),
          ),
        ),
      ]),
      const SizedBox(height: Space.x4),
      AppDropdown<int>(
        label: l.quantity,
        items: List.generate(10, (i) => i + 1),
        value: _qty,
        itemLabel: (q) => '$q',
        onChanged: (v) => setState(() => _qty = v ?? _qty),
      ),
      const SizedBox(height: Space.x4),
      AppTextField(label: l.notes, hint: l.notesHint, controller: _notes, maxLines: 3, maxLength: 500, optional: true, optionalLabel: l.commonOptional),
    ];
  }

  List<Widget> _prescription(BuildContext context) {
    final l = context.l10n;
    return [
      SwitchListTile(
        value: _rx,
        onChanged: (v) => setState(() => _rx = v),
        contentPadding: EdgeInsets.zero,
        title: Text(l.requiresPrescription, style: context.text.titleSmall),
      ),
      const SizedBox(height: Space.x2),
      InfoBanner(text: l.prescriptionHint, icon: AppIcons.lock),
      const SizedBox(height: Space.x5),
      FilePickerGrid(files: _files, max: 3, addLabel: l.prescriptionAdd, onChanged: (f) => setState(() => _files = f)),
    ];
  }

  List<Widget> _contact(BuildContext context) {
    final l = context.l10n;
    return [
      InfoBanner(text: l.contactPrivacy, icon: AppIcons.shieldCheck),
      const SizedBox(height: Space.x4),
      AppTextField(
        label: l.contactName,
        controller: _contactName,
        icon: AppIcons.user,
        maxLength: 80,
        validator: (v) => Validators.lengthBetween(v ?? '', 2, 80) ? null : l.commonRequiredField,
      ),
      const SizedBox(height: Space.x4),
      AppTextField(label: l.contactAddress, controller: _address, icon: AppIcons.mapPin, maxLength: 200, optional: true, optionalLabel: l.commonOptional),
      const SizedBox(height: Space.x2),
      SwitchListTile(
        value: _forOther,
        onChanged: (v) => setState(() => _forOther = v),
        contentPadding: EdgeInsets.zero,
        title: Text(l.requestForSomeoneElse, style: context.text.titleSmall),
      ),
      if (_forOther) ...[
        AppTextField(
          label: l.patientName,
          controller: _patient,
          maxLength: 80,
          validator: (v) => !_forOther || Validators.lengthBetween(v ?? '', 2, 80) ? null : l.commonRequiredField,
        ),
        const SizedBox(height: Space.x4),
        AppTextField(label: l.relation, controller: _relation, maxLength: 40, optional: true, optionalLabel: l.commonOptional),
      ],
    ];
  }

  List<Widget> _facility(BuildContext context) {
    final l = context.l10n;
    return [
      InfoBanner(text: l.dropoffHint, icon: AppIcons.building),
      const SizedBox(height: Space.x4),
      AppDropdown<String>(
        label: l.governorate,
        items: egyptGovernorates,
        value: _gov,
        itemLabel: (g) => g,
        onChanged: (v) => setState(() {
          _gov = v ?? _gov;
          _facilityId = null;
        }),
      ),
      const SizedBox(height: Space.x4),
      AsyncView(
        value: ref.watch(_facilitiesProvider(_gov)),
        loading: const SkeletonList(count: 2, padding: EdgeInsets.zero),
        onRetry: () => ref.invalidate(_facilitiesProvider(_gov)),
        data: (items) => items.isEmpty
            ? EmptyState(icon: AppIcons.building, title: l.dropoffNone, body: '')
            : Column(children: [
                for (final f in items) ...[
                  FacilityCard(facility: f, selected: _facilityId == f.id, onTap: () => setState(() => _facilityId = f.id)),
                  const SizedBox(height: Space.gap),
                ],
              ]),
      ),
      const SizedBox(height: Space.x2),
      InfoBanner(text: l.medicalDisclaimer, tone: Tone.neutral, icon: AppIcons.shieldCheck),
    ];
  }
}

// ---------------------------------------------------------------- my list
final _myRequestsProvider = StreamProvider.autoDispose<List<MedRequest>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(requestRepoProvider).mine(uid);
});

class MyRequestsScreen extends ConsumerWidget {
  const MyRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.myRequests), automaticallyImplyLeading: false),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/request/new'),
        icon: const Icon(AppIcons.add),
        label: Text(l.requestTitle),
      ),
      body: AsyncView(
        value: ref.watch(_myRequestsProvider),
        onRetry: () => ref.invalidate(_myRequestsProvider),
        data: (items) => items.isEmpty
            ? EmptyState(icon: AppIcons.file, title: l.myRequestsEmpty, body: l.myRequestsEmptyBody)
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(Space.screen, Space.screen, Space.screen, 96),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: Space.gap),
                itemBuilder: (_, i) => RequestCard(request: items[i], onTap: () => context.push('/requests/${items[i].id}')),
              ),
      ),
    );
  }
}

// ------------------------------------------------------------------ detail
final requestProvider = StreamProvider.autoDispose.family<MedRequest?, String>(
  (ref, id) => ref.watch(requestRepoProvider).watch(id),
);
final requestEventsProvider = StreamProvider.autoDispose.family<List<TimelineEvent>, String>(
  (ref, id) => ref.watch(requestRepoProvider).events(id),
);

class RequestDetailScreen extends ConsumerWidget {
  const RequestDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.requestDetails),
        actions: [
          IconButton(
            tooltip: l.reportProblem,
            icon: const Icon(AppIcons.flag),
            onPressed: () => context.push('/report?type=request&id=$id'),
          ),
        ],
      ),
      body: AsyncView(
        value: ref.watch(requestProvider(id)),
        onRetry: () => ref.invalidate(requestProvider(id)),
        data: (r) {
          if (r == null) return EmptyState(icon: AppIcons.inbox, title: l.errorGeneric, body: '');
          final facility = ref.watch(facilityByIdProvider(r.facilityId)).value;
          final events = ref.watch(requestEventsProvider(id)).value ?? const [];
          return ListView(
            padding: const EdgeInsets.all(Space.screen),
            children: [
              Row(children: [
                Expanded(child: Text(r.medicineName, style: context.text.headlineSmall)),
                StatusBadge(label: requestStatusLabel(l, r.status), tone: requestStatusTone(r.status)),
              ]),
              const SizedBox(height: Space.x4),
              if (r.status == RequestStatus.needsInfo) _InfoRequestCard(request: r),
              if (r.status == RequestStatus.rejected) _RejectedCard(request: r),
              if (r.status == RequestStatus.approved)
                InfoBanner(
                  title: l.statusApproved,
                  text: (ref.watch(platformSettingsProvider).value?.dispensingEnabled ?? false)
                      ? l.approvedPickupBody
                      : l.dispensingDisabled,
                  tone: Tone.success,
                  icon: AppIcons.success,
                ),
              if (r.status == RequestStatus.approved || r.status == RequestStatus.fulfilled) ...[
                const SizedBox(height: Space.x4),
                HandoverReceiptCard(requestId: r.id, medicineName: r.medicineName, quantity: r.quantity),
              ],
              const SizedBox(height: Space.x4),
              AppCard(
                child: Column(children: [
                  InfoRow(label: l.activeIngredient, value: r.activeIngredient),
                  InfoRow(label: l.strength, value: r.strength),
                  InfoRow(label: l.dosageForm, value: dosageFormLabel(l, r.dosageForm)),
                  InfoRow(label: l.quantity, value: '${r.quantity}'),
                  InfoRow(label: l.notes, value: r.notes),
                ]),
              ),
              const SizedBox(height: Space.x4),
              if (r.prescriptionFiles > 0) ...[
                SectionHeader(title: l.requestStepPrescription),
                Wrap(spacing: Space.x3, runSpacing: Space.x3, children: [
                  for (var i = 0; i < r.prescriptionFiles; i++) SecureFileTile(path: RequestRepository.prescriptionPath(r, i)),
                ]),
                const SizedBox(height: Space.x4),
              ],
              SectionHeader(title: l.requestStepFacility),
              if (facility != null) FacilityCard(facility: facility),
              const SizedBox(height: Space.section),
              SectionHeader(title: l.requestTimeline),
              if (events.isEmpty) Text(l.homeNoUpdates, style: context.text.bodySmall) else Timeline(events: events),
              if (r.status == RequestStatus.submitted || r.status == RequestStatus.needsInfo) ...[
                const SizedBox(height: Space.x4),
                SecondaryButton(
                  label: l.cancelRequest,
                  icon: AppIcons.close,
                  color: context.colors.error,
                  onPressed: () async {
                    if (!await confirmDialog(context, title: l.cancelRequestConfirm, destructive: true)) return;
                    try {
                      await ref.read(requestRepoProvider).cancel(r.id);
                    } catch (e) {
                      if (context.mounted) showError(context, e);
                    }
                  },
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _InfoRequestCard extends ConsumerStatefulWidget {
  const _InfoRequestCard({required this.request});
  final MedRequest request;

  @override
  ConsumerState<_InfoRequestCard> createState() => _InfoRequestCardState();
}

class _InfoRequestCardState extends ConsumerState<_InfoRequestCard> {
  final _reply = TextEditingController();
  List<UploadFile> _files = [];
  bool _busy = false;

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_reply.text.trim().length < 2) return;
    setState(() => _busy = true);
    try {
      await ref.read(requestRepoProvider).respondToInfo(r: widget.request, response: _reply.text, newFiles: _files);
      if (mounted) showToast(context, context.l10n.actionDone);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AppCard(
      color: context.colors.warningSoft,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(AppIcons.alert, color: context.colors.warning),
          const SizedBox(width: Space.x2),
          Text(l.infoRequested, style: context.text.titleMedium?.copyWith(color: context.colors.warning)),
        ]),
        const SizedBox(height: Space.x2),
        Text(widget.request.infoRequest, style: context.text.bodyMedium),
        const SizedBox(height: Space.x4),
        AppTextField(label: l.infoResponse, controller: _reply, maxLines: 3, maxLength: 500, onChanged: (_) => setState(() {})),
        const SizedBox(height: Space.x3),
        FilePickerGrid(files: _files, max: 3, addLabel: l.prescriptionAdd, onChanged: (f) => setState(() => _files = f)),
        const SizedBox(height: Space.x4),
        PrimaryButton(label: l.sendResponse, loading: _busy, onPressed: _reply.text.trim().length >= 2 ? _send : null),
      ]),
    );
  }
}

class _RejectedCard extends ConsumerWidget {
  const _RejectedCard({required this.request});
  final MedRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      InfoBanner(title: l.rejectionReason, text: request.rejectionReason, tone: Tone.error, icon: AppIcons.error),
      const SizedBox(height: Space.x3),
      if (request.appealCount == 0)
        SecondaryButton(
          label: l.appeal,
          icon: AppIcons.flag,
          onPressed: () async {
            final reason = await textInputSheet(
              context,
              title: l.appeal,
              hint: l.appealHint,
              submitLabel: l.commonSubmit,
              minLength: 10,
              maxLength: 800,
            );
            if (reason == null) return;
            try {
              await ref.read(requestRepoProvider).appeal(request.id, reason);
              if (context.mounted) showToast(context, l.appealSent);
            } catch (e) {
              if (context.mounted) showError(context, e);
            }
          },
        )
      else
        Text(l.appealUsed, style: context.text.bodySmall, textAlign: TextAlign.center),
    ]);
  }
}
