import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/models.dart';
import '../../data/repositories/donation_repository.dart';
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
import '../engagement/campaign_screens.dart' show CampaignPicker;

/// "Donate" tab: rules first, then the form.
class DonateIntroScreen extends StatelessWidget {
  const DonateIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.donateTitle), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          const _DonationRules(),
          const SizedBox(height: Space.gap),
          AppCard(
            onTap: () => context.push('/donation-guide'),
            child: Row(children: [
              const IconTile(icon: AppIcons.listChecks, tone: Tone.success),
              const SizedBox(width: Space.x3),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.donationGuideTitle, style: context.text.titleSmall),
                  Text(l.donationGuideTeaser, style: context.text.bodySmall),
                ]),
              ),
              Icon(AppIcons.forward(context)),
            ]),
          ),
          const SizedBox(height: Space.gap),
          AppCard(
            onTap: () => context.push('/campaigns'),
            child: Row(children: [
              const IconTile(icon: AppIcons.target, tone: Tone.warning),
              const SizedBox(width: Space.x3),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.campaignsTitle, style: context.text.titleSmall),
                  Text(l.campaignsTeaser, style: context.text.bodySmall),
                ]),
              ),
              Icon(AppIcons.forward(context)),
            ]),
          ),
          const SizedBox(height: Space.x4),
          InfoBanner(text: l.dropoffHint, icon: AppIcons.building),
          const SizedBox(height: Space.x6),
          PrimaryButton(label: l.donateTitle, icon: AppIcons.add, onPressed: () => context.push('/donate')),
        ],
      ),
    );
  }
}

class _DonationRules extends StatelessWidget {
  const _DonationRules();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.donateRulesTitle, style: context.text.titleLarge),
        const SizedBox(height: Space.x2),
        for (final (icon, t) in [
          (AppIcons.packageCheck, l.donateRule1),
          (AppIcons.calendar, l.donateRule2),
          (AppIcons.alert, l.donateRule3),
          (AppIcons.heartHandshake, l.donateRule4),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.x2),
            child: Row(children: [
              Icon(icon, size: IconSizes.m, color: context.colors.primary),
              const SizedBox(width: Space.x3),
              Expanded(child: Text(t, style: context.text.bodyMedium)),
            ]),
          ),
      ]),
    );
  }
}

final _facilitiesByGovProvider = StreamProvider.autoDispose.family<List<Facility>, String>(
  (ref, gov) => ref.watch(facilityRepoProvider).approved(governorate: gov),
);

/// Multi-step donation form.
class DonateScreen extends ConsumerStatefulWidget {
  const DonateScreen({super.key, this.initialName, this.campaignId});

  /// Prefilled medicine name (e.g. from an expiry reminder).
  final String? initialName;

  /// Count the donation toward this campaign.
  final String? campaignId;

  @override
  ConsumerState<DonateScreen> createState() => _DonateScreenState();
}

class _DonateScreenState extends ConsumerState<DonateScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _ingredient = TextEditingController();
  final _strength = TextEditingController();
  final _storage = TextEditingController();
  int _step = 0;
  String _form0 = 'tablets';
  String? _category;
  int _qty = 1;
  late int _year = DateTime.now().year + 1;
  int _month = 12;
  List<UploadFile> _photos = [];
  String _gov = '';
  String? _facilityId;
  bool _rulesAccepted = false;
  bool _busy = false;
  late String? _campaignId = widget.campaignId;

  @override
  void initState() {
    super.initState();
    _name.text = widget.initialName ?? '';
    _gov = ref.read(currentUserProvider).value?.governorate ?? egyptGovernorates.first;
  }

  @override
  void dispose() {
    for (final c in [_name, _ingredient, _strength, _storage]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _expiryOk => Validators.expiryAcceptable(_year, _month);

  bool _validateStep() {
    final l = context.l10n;
    switch (_step) {
      case 0:
        final ok = _form.currentState!.validate();
        if (ok && !_expiryOk) showToast(context, l.expiryTooSoon, error: true);
        return ok && _expiryOk;
      case 1:
        if (_photos.isEmpty) showToast(context, l.photosRequired, error: true);
        return _photos.isNotEmpty;
      case 2:
        if (_facilityId == null) showToast(context, l.facilityChoose, error: true);
        return _facilityId != null;
      default:
        return _rulesAccepted;
    }
  }

  Future<void> _submit() async {
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;
    final phone = await ensureVerifiedPhone(context, ref);
    if (phone == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final id = await ref.read(donationRepoProvider).submit(
            uid,
            DonationDraft(
              medicineName: _name.text,
              activeIngredient: _ingredient.text,
              strength: _strength.text,
              dosageForm: _form0,
              quantity: _qty,
              category: _category ?? '',
              expiryYear: _year,
              expiryMonth: _month,
              storageNote: _storage.text,
              governorate: _gov,
              dropoffFacilityId: _facilityId!,
              photos: _photos,
            ),
          );
      final campaign = _campaignId;
      if (campaign != null) {
        // Best effort: the donation itself is saved either way.
        await ref.read(engagementRepoProvider).linkDonationToCampaign(id, campaign).catchError((Object _) {});
      }
      if (!mounted) return;
      final l = context.l10n;
      await showSuccessSheet(context, title: l.donateSuccessTitle, body: l.donateSuccessBody);
      if (mounted) context.pushReplacement('/donations/$id');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final steps = [l.donateStepMedicine, l.donateStepPhotos, l.donateStepDropoff, l.donateStepReview];
    return Scaffold(
      appBar: AppBar(title: Text(l.donateTitle)),
      body: Column(
        children: [
          StepHeader(steps: steps, current: _step),
          Expanded(
            child: Form(
              key: _form,
              child: AnimatedSwitcher(
                duration: Motion.of(context, Motion.base),
                child: KeyedSubtree(
                  key: ValueKey(_step),
                  child: ListView(
                    padding: const EdgeInsets.all(Space.screen),
                    children: switch (_step) {
                      0 => _medicineStep(context),
                      1 => _photosStep(context),
                      2 => _dropoffStep(context),
                      _ => _reviewStep(context),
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
            submitLabel: l.donateSubmit,
            nextEnabled: _step < steps.length - 1 || _rulesAccepted,
            onBack: () => setState(() => _step--),
            onNext: () {
              if (!_validateStep()) return;
              if (_step == steps.length - 1) {
                _submit();
              } else {
                setState(() => _step++);
              }
            },
          ),
        ],
      ),
    );
  }

  List<Widget> _medicineStep(BuildContext context) {
    final l = context.l10n;
    final now = DateTime.now();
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
            value: _form0,
            itemLabel: (k) => dosageFormLabel(l, k),
            onChanged: (v) => setState(() => _form0 = v ?? _form0),
          ),
        ),
      ]),
      const SizedBox(height: Space.x4),
      AppDropdown<String>(
        label: l.category,
        items: medicineCategories,
        value: _category,
        itemLabel: (c) => c,
        onChanged: (v) => setState(() => _category = v),
      ),
      const SizedBox(height: Space.x4),
      Text(l.quantity, style: context.text.titleSmall),
      const SizedBox(height: Space.x2),
      Row(children: [
        IconButton.outlined(
          tooltip: '-',
          onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
          icon: const Icon(AppIcons.remove),
        ),
        Expanded(child: Text('$_qty', style: context.text.headlineSmall, textAlign: TextAlign.center)),
        IconButton.outlined(
          tooltip: '+',
          onPressed: _qty < 100 ? () => setState(() => _qty++) : null,
          icon: const Icon(AppIcons.add),
        ),
      ]),
      const SizedBox(height: Space.x4),
      Text(l.expiry, style: context.text.titleSmall),
      const SizedBox(height: Space.x2),
      Row(children: [
        Expanded(
          child: AppDropdown<int>(
            label: l.expiryMonth,
            items: List.generate(12, (i) => i + 1),
            value: _month,
            itemLabel: (m) => m.toString().padLeft(2, '0'),
            onChanged: (v) => setState(() => _month = v ?? _month),
          ),
        ),
        const SizedBox(width: Space.gap),
        Expanded(
          child: AppDropdown<int>(
            label: l.expiryYear,
            items: List.generate(12, (i) => now.year + i),
            value: _year,
            itemLabel: (y) => '$y',
            onChanged: (v) => setState(() => _year = v ?? _year),
          ),
        ),
      ]),
      if (!_expiryOk) ...[
        const SizedBox(height: Space.x3),
        InfoBanner(text: l.expiryTooSoon, tone: Tone.error, icon: AppIcons.alert),
      ],
      const SizedBox(height: Space.x4),
      AppTextField(
        label: l.storageNote,
        hint: l.storageNoteHint,
        controller: _storage,
        maxLines: 3,
        maxLength: 300,
        optional: true,
        optionalLabel: l.commonOptional,
      ),
    ];
  }

  List<Widget> _photosStep(BuildContext context) {
    final l = context.l10n;
    return [
      InfoBanner(text: l.photosHint, icon: AppIcons.camera),
      const SizedBox(height: Space.x5),
      FilePickerGrid(files: _photos, max: 4, addLabel: l.photosAdd, onChanged: (f) => setState(() => _photos = f)),
    ];
  }

  List<Widget> _dropoffStep(BuildContext context) {
    final l = context.l10n;
    final facilities = ref.watch(_facilitiesByGovProvider(_gov));
    return [
      InfoBanner(text: l.dropoffHint, icon: AppIcons.shieldCheck),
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
        value: facilities,
        loading: const SkeletonList(count: 2, padding: EdgeInsets.zero),
        onRetry: () => ref.invalidate(_facilitiesByGovProvider(_gov)),
        data: (items) => items.isEmpty
            ? EmptyState(icon: AppIcons.building, title: l.dropoffNone, body: l.dropoffHint)
            : Column(children: [
                for (final f in items) ...[
                  FacilityCard(facility: f, selected: _facilityId == f.id, onTap: () => setState(() => _facilityId = f.id)),
                  const SizedBox(height: Space.gap),
                ],
              ]),
      ),
    ];
  }

  List<Widget> _reviewStep(BuildContext context) {
    final l = context.l10n;
    return [
      AppCard(
        child: Column(children: [
          InfoRow(label: l.medicineName, value: _name.text, icon: AppIcons.pill),
          InfoRow(label: l.activeIngredient, value: _ingredient.text),
          InfoRow(label: l.strength, value: _strength.text),
          InfoRow(label: l.dosageForm, value: dosageFormLabel(l, _form0)),
          InfoRow(label: l.quantity, value: '$_qty'),
          InfoRow(label: l.expiry, value: '${_month.toString().padLeft(2, '0')}/$_year', icon: AppIcons.calendar),
          InfoRow(label: l.governorate, value: _gov, icon: AppIcons.mapPin),
        ]),
      ),
      const SizedBox(height: Space.x4),
      CampaignPicker(governorate: _gov, value: _campaignId, onChanged: (v) => setState(() => _campaignId = v)),
      const _DonationRules(),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          icon: const Icon(AppIcons.listChecks, size: IconSizes.s),
          label: Text(l.donationGuideTitle),
          onPressed: () => context.push('/donation-guide?donate=0'),
        ),
      ),
      CheckboxListTile(
        value: _rulesAccepted,
        onChanged: (v) => setState(() => _rulesAccepted = v ?? false),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        title: Text(l.donateRulesAccept, style: context.text.titleSmall),
      ),
    ];
  }
}

// ------------------------------------------------------------ my donations
final _myDonationsProvider = StreamProvider.autoDispose<List<Donation>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(donationRepoProvider).mine(uid);
});

class MyDonationsScreen extends ConsumerWidget {
  const MyDonationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.myDonations), automaticallyImplyLeading: false),
      body: AsyncView(
        value: ref.watch(_myDonationsProvider),
        onRetry: () => ref.invalidate(_myDonationsProvider),
        data: (items) => items.isEmpty
            ? EmptyState(
                icon: AppIcons.packageCheck,
                title: l.myDonationsEmpty,
                body: l.myDonationsEmptyBody,
                actionLabel: l.donateTitle,
                onAction: () => context.push('/donate'),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(Space.screen),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: Space.gap),
                itemBuilder: (_, i) => DonationCard(donation: items[i], onTap: () => context.push('/donations/${items[i].id}')),
              ),
      ),
    );
  }
}

// --------------------------------------------------------- donation detail
final donationProvider = StreamProvider.autoDispose.family<Donation?, String>(
  (ref, id) => ref.watch(donationRepoProvider).watch(id),
);

final facilityByIdProvider = FutureProvider.autoDispose.family<Facility?, String>(
  (ref, id) => ref.watch(facilityRepoProvider).get(id),
);

class DonationDetailScreen extends ConsumerWidget {
  const DonationDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.donationDetails)),
      body: AsyncView(
        value: ref.watch(donationProvider(id)),
        onRetry: () => ref.invalidate(donationProvider(id)),
        data: (d) {
          if (d == null) return EmptyState(icon: AppIcons.inbox, title: l.errorGeneric, body: '');
          final facility = ref.watch(facilityByIdProvider(d.dropoffFacilityId)).value;
          return ListView(
            padding: const EdgeInsets.all(Space.screen),
            children: [
              Row(children: [
                Expanded(child: Text(d.medicineName, style: context.text.headlineSmall)),
                StatusBadge(label: donationStatusLabel(l, d.status), tone: donationStatusTone(d.status)),
              ]),
              const SizedBox(height: Space.x4),
              _DonationProgress(status: d.status),
              if (d.status == DonationStatus.rejected && d.rejectionReason.isNotEmpty) ...[
                const SizedBox(height: Space.x4),
                InfoBanner(title: l.rejectionReason, text: d.rejectionReason, tone: Tone.error, icon: AppIcons.error),
              ],
              const SizedBox(height: Space.x4),
              AppCard(
                child: Column(children: [
                  InfoRow(label: l.activeIngredient, value: d.activeIngredient),
                  InfoRow(label: l.strength, value: d.strength),
                  InfoRow(label: l.dosageForm, value: dosageFormLabel(l, d.dosageForm)),
                  InfoRow(label: l.quantity, value: '${d.quantity}'),
                  InfoRow(label: l.expiry, value: d.expiryLabel, icon: AppIcons.calendar),
                  InfoRow(label: l.storageNote, value: d.storageNote),
                ]),
              ),
              const SizedBox(height: Space.x4),
              SectionHeader(title: l.donateStepDropoff),
              if (facility != null) FacilityCard(facility: facility),
              const SizedBox(height: Space.x4),
              SectionHeader(title: l.donateStepPhotos),
              Wrap(spacing: Space.x3, runSpacing: Space.x3, children: [
                for (var i = 0; i < d.photoCount; i++) SecureFileTile(path: DonationRepository.photoPath(d, i)),
              ]),
              if (d.status == DonationStatus.submitted) ...[
                const SizedBox(height: Space.x6),
                SecondaryButton(
                  label: l.withdrawDonation,
                  icon: AppIcons.close,
                  color: context.colors.error,
                  onPressed: () async {
                    if (!await confirmDialog(context, title: l.withdrawConfirm, destructive: true)) return;
                    try {
                      await ref.read(donationRepoProvider).withdraw(d.id);
                      HapticFeedback.mediumImpact();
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

class _DonationProgress extends StatelessWidget {
  const _DonationProgress({required this.status});
  final DonationStatus status;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    const flow = [
      DonationStatus.submitted,
      DonationStatus.underReview,
      DonationStatus.accepted,
      DonationStatus.received,
      DonationStatus.available,
    ];
    final reached = flow.indexOf(status);
    if (reached < 0) return const SizedBox.shrink();
    final c = context.colors;
    return AppCard(
      child: Column(children: [
        for (var i = 0; i < flow.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.x1),
            child: Row(children: [
              Icon(i <= reached ? AppIcons.success : AppIcons.clock,
                  size: IconSizes.m, color: i <= reached ? c.success : c.textSecondary),
              const SizedBox(width: Space.x3),
              Text(donationStatusLabel(l, flow[i]),
                  style: context.text.bodyMedium?.copyWith(
                    fontWeight: i == reached ? FontWeight.w600 : FontWeight.w400,
                    color: i <= reached ? c.textPrimary : c.textSecondary,
                  )),
            ]),
          ),
      ]),
    );
  }
}
