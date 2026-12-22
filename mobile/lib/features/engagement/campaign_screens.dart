import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/engagement_models.dart';
import '../../domain/enums.dart';
import '../../domain/validators.dart';
import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/feedback.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/states.dart';

/// Campaigns visible to me: running ones plus my own (admins: all).
final campaignsProvider = FutureProvider.autoDispose<List<Campaign>>((ref) {
  final role = ref.watch(currentUserProvider).value?.role;
  return ref.watch(engagementRepoProvider).campaigns(all: role == UserRole.admin);
});

/// Running campaigns a donation in [governorate] can join.
final runningCampaignsProvider = FutureProvider.autoDispose.family<List<Campaign>, String>((ref, governorate) async {
  final all = await ref.watch(engagementRepoProvider).campaigns();
  return all.where((c) => c.running && (c.governorate.isEmpty || c.governorate == governorate)).toList();
});

String campaignStatusLabel(AppLocalizations l, CampaignStatus s) => switch (s) {
      CampaignStatus.pending => l.campaignPending,
      CampaignStatus.active => l.campaignActive,
      CampaignStatus.ended => l.campaignEnded,
      CampaignStatus.rejected => l.campaignRejected,
    };

Tone campaignTone(CampaignStatus s) => switch (s) {
      CampaignStatus.pending => Tone.warning,
      CampaignStatus.active => Tone.success,
      CampaignStatus.ended => Tone.neutral,
      CampaignStatus.rejected => Tone.error,
    };

class CampaignsScreen extends ConsumerWidget {
  const CampaignsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final role = ref.watch(currentUserProvider).value?.role;
    final canCreate = role == UserRole.admin || role == UserRole.charity;
    return Scaffold(
      appBar: AppBar(title: Text(l.campaignsTitle)),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () async {
                final saved = await context.push<bool>('/campaigns/new');
                if (saved == true) ref.invalidate(campaignsProvider);
              },
              icon: const Icon(AppIcons.add),
              label: Text(l.campaignNew),
            )
          : null,
      body: AsyncView(
        value: ref.watch(campaignsProvider),
        onRetry: () => ref.invalidate(campaignsProvider),
        data: (items) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(campaignsProvider),
          child: items.isEmpty
              ? ListView(children: [
                  const SizedBox(height: Space.x12),
                  EmptyState(icon: AppIcons.target, title: l.campaignsEmpty, body: l.campaignsEmptyBody),
                ])
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(Space.screen, Space.screen, Space.screen, 96),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Space.gap),
                  itemBuilder: (_, i) => CampaignCard(campaign: items[i], admin: role == UserRole.admin),
                ),
        ),
      ),
    );
  }
}

class CampaignCard extends ConsumerWidget {
  const CampaignCard({super.key, required this.campaign, this.admin = false});
  final Campaign campaign;
  final bool admin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final k = campaign;
    final fmt = NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag());
    final pct = (k.progress * 100).round();
    final role = ref.watch(currentUserProvider).value?.role;

    Future<void> setStatus(CampaignStatus s) async {
      String? reason;
      if (s == CampaignStatus.rejected) {
        reason = await textInputSheet(
          context,
          title: l.campaignRejectReason,
          hint: l.campaignRejectReason,
          submitLabel: l.campaignReject,
          minLength: 3,
          destructive: true,
        );
        if (reason == null) return;
      } else if (!await confirmDialog(context, title: campaignStatusLabel(l, s))) {
        return;
      }
      try {
        await ref.read(engagementRepoProvider).setCampaignStatus(k.id, s, reason: reason);
        ref.invalidate(campaignsProvider);
      } catch (e) {
        if (context.mounted) showError(context, e);
      }
    }

    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const IconTile(icon: AppIcons.target, tone: Tone.primary),
          const SizedBox(width: Space.x3),
          Expanded(child: Text(k.title, style: context.text.titleMedium)),
          if (k.status != CampaignStatus.active || k.mine || admin)
            StatusBadge(label: campaignStatusLabel(l, k.status), tone: campaignTone(k.status)),
        ]),
        if (k.description.isNotEmpty) ...[
          const SizedBox(height: Space.x2),
          Text(k.description, style: context.text.bodyMedium),
        ],
        if (k.keywords.isNotEmpty) ...[
          const SizedBox(height: Space.x2),
          Wrap(spacing: Space.x1, runSpacing: Space.x1, children: [
            for (final w in k.keywords) Chip(label: Text(w), visualDensity: VisualDensity.compact),
          ]),
        ],
        const SizedBox(height: Space.x3),
        ClipRRect(
          borderRadius: Radii.smallR,
          child: LinearProgressIndicator(value: k.progress, minHeight: 10, backgroundColor: c.surfaceMuted),
        ),
        const SizedBox(height: Space.x2),
        Row(children: [
          Expanded(
            child: Text(l.campaignProgress(fmt.format(k.boxesCollected), fmt.format(k.targetBoxes)),
                style: context.text.labelLarge),
          ),
          Text('$pct%', style: context.text.labelLarge?.copyWith(color: c.primary)),
        ]),
        const SizedBox(height: Space.x1),
        Wrap(spacing: Space.x3, children: [
          if (k.boxesPledged > 0) Text(l.campaignPledged(k.boxesPledged), style: context.text.bodySmall),
          Text(l.campaignDonors(k.donors), style: context.text.bodySmall),
          if (k.running) Text(l.campaignDaysLeft(k.daysLeft), style: context.text.bodySmall),
          Text(k.governorate.isEmpty ? l.infoAllGovernorates : k.governorate, style: context.text.bodySmall),
          if (k.facilityName.isNotEmpty) Text(k.facilityName, style: context.text.bodySmall),
        ]),
        if (k.status == CampaignStatus.rejected && k.rejectionReason.isNotEmpty) ...[
          const SizedBox(height: Space.x2),
          InfoBanner(text: k.rejectionReason, tone: Tone.error),
        ],
        if (k.running && (role == UserRole.donor || role == UserRole.beneficiary)) ...[
          const SizedBox(height: Space.x3),
          PrimaryButton(
            label: l.campaignDonate,
            icon: AppIcons.heartHandshake,
            onPressed: () async {
              final user = ref.read(currentUserProvider).value;
              if (user != null && user.role != UserRole.donor) {
                await ref.read(userRepoProvider).switchIndividualRole(user.id, UserRole.donor);
              }
              if (context.mounted) context.push('/donate?campaign=${k.id}');
            },
          ),
        ],
        if (admin || (k.mine && k.status == CampaignStatus.pending)) ...[
          const SizedBox(height: Space.x3),
          Wrap(spacing: Space.x2, runSpacing: Space.x2, children: [
            if (admin || k.status == CampaignStatus.pending)
              OutlinedButton.icon(
                icon: const Icon(AppIcons.edit, size: IconSizes.s),
                label: Text(l.commonEdit),
                onPressed: () async {
                  final saved = await context.push<bool>('/campaigns/edit', extra: k);
                  if (saved == true) ref.invalidate(campaignsProvider);
                },
              ),
            if (admin && k.status == CampaignStatus.pending) ...[
              FilledButton.icon(
                icon: const Icon(AppIcons.success, size: IconSizes.s),
                label: Text(l.campaignApprove),
                onPressed: () => setStatus(CampaignStatus.active),
              ),
              OutlinedButton.icon(
                icon: Icon(AppIcons.close, size: IconSizes.s, color: c.error),
                label: Text(l.campaignReject, style: TextStyle(color: c.error)),
                onPressed: () => setStatus(CampaignStatus.rejected),
              ),
            ],
            if (admin && k.status == CampaignStatus.active)
              OutlinedButton.icon(
                icon: const Icon(AppIcons.clock, size: IconSizes.s),
                label: Text(l.campaignEnd),
                onPressed: () => setStatus(CampaignStatus.ended),
              ),
          ]),
        ],
      ]),
    );
  }
}

/// Create or edit a campaign (admin, or a charity — reviewed by the admin).
class CampaignFormScreen extends ConsumerStatefulWidget {
  const CampaignFormScreen({super.key, this.existing});
  final Campaign? existing;

  @override
  ConsumerState<CampaignFormScreen> createState() => _CampaignFormScreenState();
}

class _CampaignFormScreenState extends ConsumerState<CampaignFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late final _desc = TextEditingController(text: widget.existing?.description ?? '');
  late final _keywords = TextEditingController(text: widget.existing?.keywords.join('، ') ?? '');
  late final _target = TextEditingController(text: '${widget.existing?.targetBoxes ?? 100}');
  late String _gov = widget.existing?.governorate ?? '';
  late DateTime _start = widget.existing?.startsOn ?? DateTime.now();
  late DateTime _end = widget.existing?.endsOn ?? DateTime.now().add(const Duration(days: 30));
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_title, _desc, _keywords, _target]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick(bool start) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: start ? _start : _end,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (d == null) return;
    setState(() {
      if (start) {
        _start = d;
        if (_end.isBefore(_start)) _end = _start;
      } else {
        _end = d;
      }
    });
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      await ref.read(engagementRepoProvider).saveCampaign(
            id: widget.existing?.id,
            title: _title.text,
            description: _desc.text,
            keywords: _keywords.text.split(RegExp(r'[,،\n]')).map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
            targetBoxes: int.parse(_target.text.trim()),
            governorate: _gov,
            startsOn: _start,
            endsOn: _end,
          );
      if (!mounted) return;
      final l = context.l10n;
      final admin = ref.read(currentUserProvider).value?.role == UserRole.admin;
      if (widget.existing == null && !admin) {
        await showSuccessSheet(context, title: l.campaignSubmittedTitle, body: l.campaignSubmittedBody);
      }
      if (mounted) context.pop(true);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final df = DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag());
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? l.campaignNew : l.commonEdit)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(Space.screen),
          children: [
            AppTextField(
              label: l.campaignTitleField,
              hint: l.campaignTitleHint,
              controller: _title,
              icon: AppIcons.target,
              maxLength: 120,
              validator: (v) => Validators.clean(v ?? '').length < 3 ? l.commonRequiredField : null,
            ),
            const SizedBox(height: Space.gap),
            AppTextField(label: l.campaignDescription, controller: _desc, maxLines: 4, maxLength: 1000, optional: true),
            const SizedBox(height: Space.gap),
            AppTextField(
              label: l.campaignKeywords,
              helper: l.campaignKeywordsHint,
              controller: _keywords,
              icon: AppIcons.pill,
              optional: true,
            ),
            const SizedBox(height: Space.gap),
            AppTextField(
              label: l.campaignTarget,
              controller: _target,
              icon: AppIcons.packageCheck,
              keyboardType: TextInputType.number,
              validator: (v) {
                final n = int.tryParse((v ?? '').trim());
                return n == null || n < 1 || n > 100000 ? l.campaignTargetInvalid : null;
              },
            ),
            const SizedBox(height: Space.gap),
            AppDropdown<String>(
              label: l.governorate,
              items: ['', ...egyptGovernorates],
              value: _gov,
              itemLabel: (g) => g.isEmpty ? l.infoAllGovernorates : g,
              onChanged: (v) => setState(() => _gov = v ?? ''),
            ),
            const SizedBox(height: Space.gap),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(AppIcons.calendar, size: IconSizes.s),
                  label: Text('${l.campaignStarts}: ${df.format(_start)}'),
                  onPressed: () => _pick(true),
                ),
              ),
              const SizedBox(width: Space.gap),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(AppIcons.calendar, size: IconSizes.s),
                  label: Text('${l.campaignEnds}: ${df.format(_end)}'),
                  onPressed: () => _pick(false),
                ),
              ),
            ]),
            const SizedBox(height: Space.section),
            if (ref.watch(currentUserProvider).value?.role != UserRole.admin) ...[
              InfoBanner(text: l.campaignReviewNote, tone: Tone.info),
              const SizedBox(height: Space.x4),
            ],
            PrimaryButton(label: l.commonSave, loading: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}

/// Dropdown on the donation form: count this donation toward a campaign.
class CampaignPicker extends ConsumerWidget {
  const CampaignPicker({super.key, required this.governorate, required this.value, required this.onChanged});
  final String governorate;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final list = ref.watch(runningCampaignsProvider(governorate)).value ?? const [];
    if (list.isEmpty) return const SizedBox.shrink();
    final ids = ['', ...list.map((c) => c.id)];
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x4),
      child: AppDropdown<String>(
        label: l.campaignJoinLabel,
        items: ids,
        value: ids.contains(value) ? value ?? '' : '',
        itemLabel: (id) => id.isEmpty ? l.campaignNone : list.firstWhere((c) => c.id == id).title,
        onChanged: (v) => onChanged((v == null || v.isEmpty) ? null : v),
      ),
    );
  }
}
