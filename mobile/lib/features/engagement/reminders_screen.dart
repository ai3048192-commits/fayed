import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/engagement_models.dart';
import '../../domain/validators.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/feedback.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/states.dart';

final remindersProvider = StreamProvider.autoDispose<List<ExpiryReminder>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(engagementRepoProvider).reminders(uid);
});

/// "Expiry reminders": medicines kept at home; the app reminds the user
/// a few months before they expire so they can donate them in time.
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.remindersTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(AppIcons.add),
        label: Text(l.remindersAdd),
      ),
      body: AsyncView(
        value: ref.watch(remindersProvider),
        onRetry: () => ref.invalidate(remindersProvider),
        data: (items) => items.isEmpty
            ? EmptyState(
                icon: AppIcons.calendarClock,
                title: l.remindersEmpty,
                body: l.remindersEmptyBody,
                actionLabel: l.remindersAdd,
                onAction: () => _edit(context),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(Space.screen, Space.screen, Space.screen, 96),
                children: [
                  InfoBanner(text: l.remindersExplain, icon: AppIcons.calendarClock),
                  const SizedBox(height: Space.x4),
                  for (final r in items) ...[
                    _ReminderCard(reminder: r, onEdit: () => _edit(context, r)),
                    const SizedBox(height: Space.gap),
                  ],
                ],
              ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, [ExpiryReminder? r]) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => _ReminderSheet(existing: r),
      );
}

class _ReminderCard extends ConsumerWidget {
  const _ReminderCard({required this.reminder, required this.onEdit});
  final ExpiryReminder reminder;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final r = reminder;
    final (tone, status) = r.expired
        ? (Tone.error, l.remindersExpired)
        : r.stillDonatable
            ? (r.due ? (Tone.warning, l.remindersDonateNow) : (Tone.success, l.remindersMonthsLeft(r.monthsLeft)))
            : (Tone.neutral, l.remindersTooLate);
    return AppCard(
      onTap: onEdit,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconTile(icon: AppIcons.pill, tone: tone),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.medicineName, style: context.text.titleMedium),
              Text('${l.expiry}: ${r.expiryMonth}/${r.expiryYear} • ${l.quantity}: ${r.quantity}',
                  style: context.text.bodySmall),
            ]),
          ),
          StatusBadge(label: status, tone: tone),
        ]),
        if (r.stillDonatable && r.due) ...[
          const SizedBox(height: Space.x3),
          Row(children: [
            Expanded(
              child: PrimaryButton(
                label: l.remindersDonateBtn,
                icon: AppIcons.heartHandshake,
                onPressed: () => context.push('/donate?name=${Uri.encodeComponent(r.medicineName)}'),
              ),
            ),
            const SizedBox(width: Space.gap),
            IconButton(
              tooltip: l.remindersDelete,
              icon: Icon(AppIcons.trash, color: context.colors.error),
              onPressed: () => _delete(context, ref),
            ),
          ]),
        ],
      ]),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    if (!await confirmDialog(context, title: context.l10n.remindersDeleteConfirm, destructive: true)) return;
    try {
      await ref.read(engagementRepoProvider).deleteReminder(reminder.id);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }
}

class _ReminderSheet extends ConsumerStatefulWidget {
  const _ReminderSheet({this.existing});
  final ExpiryReminder? existing;

  @override
  ConsumerState<_ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends ConsumerState<_ReminderSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.medicineName ?? '');
  late int _qty = widget.existing?.quantity ?? 1;
  late int _year = widget.existing?.expiryYear ?? DateTime.now().year + 1;
  late int _month = widget.existing?.expiryMonth ?? DateTime.now().month;
  late int _remind = widget.existing?.remindMonths ?? 4;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      await ref.read(engagementRepoProvider).saveReminder(
            id: widget.existing?.id,
            medicine: _name.text,
            quantity: _qty,
            year: _year,
            month: _month,
            remindMonths: _remind,
          );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    final id = widget.existing?.id;
    if (id == null) return;
    if (!await confirmDialog(context, title: context.l10n.remindersDeleteConfirm, destructive: true)) return;
    try {
      await ref.read(engagementRepoProvider).deleteReminder(id);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final now = DateTime.now();
    final years = [for (var y = now.year; y <= now.year + 6; y++) y];
    if (!years.contains(_year)) years.insert(0, _year);
    return Padding(
      padding: EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, MediaQuery.viewInsetsOf(context).bottom + Space.screen),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(widget.existing == null ? l.remindersAdd : l.remindersEdit, style: context.text.titleLarge),
            const SizedBox(height: Space.x4),
            AppTextField(
              label: l.medicineName,
              controller: _name,
              icon: AppIcons.pill,
              maxLength: 120,
              validator: (v) => Validators.clean(v ?? '').length < 2 ? l.commonRequiredField : null,
            ),
            const SizedBox(height: Space.gap),
            Row(children: [
              Expanded(
                child: AppDropdown<int>(
                  label: l.expiryMonth,
                  items: [for (var m = 1; m <= 12; m++) m],
                  value: _month,
                  itemLabel: (m) => '$m',
                  onChanged: (v) => setState(() => _month = v ?? _month),
                ),
              ),
              const SizedBox(width: Space.gap),
              Expanded(
                child: AppDropdown<int>(
                  label: l.expiryYear,
                  items: years,
                  value: _year,
                  itemLabel: (y) => '$y',
                  onChanged: (v) => setState(() => _year = v ?? _year),
                ),
              ),
            ]),
            const SizedBox(height: Space.gap),
            Row(children: [
              Expanded(
                child: AppDropdown<int>(
                  label: l.quantity,
                  items: [for (var q = 1; q <= 20; q++) q],
                  value: _qty.clamp(1, 20),
                  itemLabel: (q) => '$q',
                  onChanged: (v) => setState(() => _qty = v ?? _qty),
                ),
              ),
              const SizedBox(width: Space.gap),
              Expanded(
                child: AppDropdown<int>(
                  label: l.remindersRemindBefore,
                  items: const [4, 5, 6, 9, 12],
                  value: const [4, 5, 6, 9, 12].contains(_remind) ? _remind : 4,
                  itemLabel: (m) => l.remindersMonths(m),
                  onChanged: (v) => setState(() => _remind = v ?? _remind),
                ),
              ),
            ]),
            const SizedBox(height: Space.x3),
            Text(l.remindersSheetHint, style: context.text.bodySmall),
            const SizedBox(height: Space.x5),
            PrimaryButton(label: l.commonSave, loading: _busy, onPressed: _save),
            if (widget.existing != null) ...[
              const SizedBox(height: Space.gap),
              SecondaryButton(label: l.remindersDelete, icon: AppIcons.trash, color: context.colors.error, onPressed: _remove),
            ],
          ]),
        ),
      ),
    );
  }
}
