import 'package:flutter_riverpod/flutter_riverpod.dart';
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

final waitlistProvider = StreamProvider.autoDispose<List<WaitlistEntry>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(engagementRepoProvider).waitlist(uid);
});

/// Asks for a medicine name and governorate, then joins the waitlist.
/// Returns true when the user was added.
Future<bool> joinWaitlistSheet(BuildContext context, WidgetRef ref, {String initialName = ''}) async {
  final added = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _JoinSheet(initialName: initialName),
  );
  if (added == true && context.mounted) {
    await showSuccessSheet(context, title: context.l10n.waitlistAddedTitle, body: context.l10n.waitlistAddedBody);
  }
  return added == true;
}

class _JoinSheet extends ConsumerStatefulWidget {
  const _JoinSheet({required this.initialName});
  final String initialName;

  @override
  ConsumerState<_JoinSheet> createState() => _JoinSheetState();
}

class _JoinSheetState extends ConsumerState<_JoinSheet> {
  late final _name = TextEditingController(text: widget.initialName);
  final _form = GlobalKey<FormState>();
  String _gov = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _gov = ref.read(currentUserProvider).value?.governorate ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      await ref.read(engagementRepoProvider).joinWaitlist(_name.text, governorate: _gov);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, MediaQuery.viewInsetsOf(context).bottom + Space.screen),
      child: Form(
        key: _form,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l.waitlistJoinTitle, style: context.text.titleLarge),
          const SizedBox(height: Space.x2),
          Text(l.waitlistJoinBody, style: context.text.bodyMedium),
          const SizedBox(height: Space.x4),
          AppTextField(
            label: l.medicineName,
            controller: _name,
            icon: AppIcons.pill,
            maxLength: 120,
            validator: (v) => Validators.clean(v ?? '').length < 2 ? l.commonRequiredField : null,
          ),
          const SizedBox(height: Space.gap),
          AppDropdown<String>(
            label: l.governorate,
            items: ['', ...egyptGovernorates],
            value: _gov,
            itemLabel: (g) => g.isEmpty ? l.infoAllGovernorates : g,
            onChanged: (v) => setState(() => _gov = v ?? ''),
          ),
          const SizedBox(height: Space.x5),
          PrimaryButton(label: l.waitlistNotifyMe, icon: AppIcons.bellRing, loading: _busy, onPressed: _submit),
        ]),
      ),
    );
  }
}

/// "Medicine waitlist": medicines the user is waiting for.
class WaitlistScreen extends ConsumerWidget {
  const WaitlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.waitlistTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => joinWaitlistSheet(context, ref),
        icon: const Icon(AppIcons.add),
        label: Text(l.waitlistAdd),
      ),
      body: AsyncView(
        value: ref.watch(waitlistProvider),
        onRetry: () => ref.invalidate(waitlistProvider),
        data: (items) => items.isEmpty
            ? EmptyState(
                icon: AppIcons.bellRing,
                title: l.waitlistEmpty,
                body: l.waitlistEmptyBody,
                actionLabel: l.waitlistAdd,
                onAction: () => joinWaitlistSheet(context, ref),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(Space.screen, Space.screen, Space.screen, 96),
                children: [
                  InfoBanner(text: l.waitlistExplain, icon: AppIcons.bellRing),
                  const SizedBox(height: Space.x4),
                  for (final w in items) ...[
                    AppCard(
                      child: Row(children: [
                        const IconTile(icon: AppIcons.pill),
                        const SizedBox(width: Space.x3),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(w.medicineName, style: context.text.titleMedium),
                            Text(w.governorate.isEmpty ? l.infoAllGovernorates : w.governorate,
                                style: context.text.bodySmall),
                            if (w.lastNotifiedAt != null)
                              Text(l.waitlistLastAlert(formatDate(context, w.lastNotifiedAt)),
                                  style: context.text.bodySmall?.copyWith(color: context.colors.success)),
                          ]),
                        ),
                        IconButton(
                          tooltip: l.waitlistRemove,
                          icon: Icon(AppIcons.trash, color: context.colors.error),
                          onPressed: () async {
                            if (!await confirmDialog(context, title: l.waitlistRemoveConfirm, destructive: true)) return;
                            try {
                              await ref.read(engagementRepoProvider).leaveWaitlist(w.id);
                            } catch (e) {
                              if (context.mounted) showError(context, e);
                            }
                          },
                        ),
                      ]),
                    ),
                    const SizedBox(height: Space.gap),
                  ],
                ],
              ),
      ),
    );
  }
}
