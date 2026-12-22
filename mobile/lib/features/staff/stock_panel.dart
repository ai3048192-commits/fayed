import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/models.dart';
import '../../data/stock_models.dart';
import '../../domain/enums.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/feedback.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/states.dart';

final stockMatchProvider = FutureProvider.autoDispose.family<StockMatch, String>(
  (ref, id) => ref.watch(requestRepoProvider).matchStock(id),
);

/// Request statuses in which the server accepts a reservation.
const _reservable = {RequestStatus.underReview, RequestStatus.pharmacyReview, RequestStatus.approved};

/// Whether the stock section belongs on this review screen.
bool showStockPanel(UserRole role, RequestStatus status) =>
    (role == UserRole.pharmacist || role == UserRole.charity || role == UserRole.admin) && _reservable.contains(status);

/// Matching suggestions and the request's reservation. The server ranks the
/// candidates and explains each one; it never substitutes on its own. A
/// substitute needs the facility pharmacist and a written reason.
class StockPanel extends ConsumerStatefulWidget {
  const StockPanel({super.key, required this.request});
  final MedRequest request;

  @override
  ConsumerState<StockPanel> createState() => _StockPanelState();
}

class _StockPanelState extends ConsumerState<StockPanel> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) showToast(context, done);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      ref.invalidate(stockMatchProvider(widget.request.id));
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reserve(StockMatch m, StockCandidate c) async {
    final l = context.l10n;
    final max = c.freeQuantity < m.requestQuantity ? c.freeQuantity : m.requestQuantity;
    final picked = await showModalBottomSheet<(int, String?)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ReserveSheet(candidate: c, max: max, initial: c.suggestedQuantity.clamp(1, max)),
    );
    if (picked == null || !mounted) return;
    final repo = ref.read(requestRepoProvider);
    await _run(
      () => repo.reserveStock(
        requestId: widget.request.id,
        donationId: c.donationId,
        quantity: picked.$1,
        substitutionNote: picked.$2,
      ),
      l.stockReservedDone,
    );
  }

  Future<void> _release() async {
    final l = context.l10n;
    final reason = await textInputSheet(context,
        title: l.stockRelease, hint: l.stockReleaseReason, submitLabel: l.stockRelease, minLength: 3, destructive: true);
    if (reason == null || !mounted) return;
    final repo = ref.read(requestRepoProvider);
    await _run(() => repo.releaseStock(requestId: widget.request.id, reason: reason), l.stockReleasedDone);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final id = widget.request.id;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader(title: l.stockTitle),
      AsyncView(
        value: ref.watch(stockMatchProvider(id)),
        loading: const Skeleton(height: 96, radius: Radii.card),
        onRetry: () => ref.invalidate(stockMatchProvider(id)),
        data: (m) {
          final res = m.reservation;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            InfoBanner(text: m.canReserve ? l.stockNote : l.stockViewOnly, tone: Tone.neutral, icon: AppIcons.shieldCheck),
            const SizedBox(height: Space.x3),
            if (res != null) ...[
              _ReservationCard(reservation: res),
              if (m.canReserve) ...[
                const SizedBox(height: Space.x2),
                SecondaryButton(
                  label: l.stockRelease,
                  icon: AppIcons.packageX,
                  color: context.colors.error,
                  onPressed: _busy ? null : _release,
                ),
              ],
              const SizedBox(height: Space.x3),
            ],
            if (m.candidates.isEmpty && res == null)
              InfoBanner(text: l.stockNone, tone: Tone.neutral, icon: AppIcons.package),
            for (final c in m.candidates) ...[
              _CandidateCard(
                candidate: c,
                onReserve: res == null && m.canReserve && c.sameFacility && (c.exact || m.canApproveSubstitute) && !_busy
                    ? () => _reserve(m, c)
                    : null,
              ),
              const SizedBox(height: Space.gap),
            ],
          ]);
        },
      ),
    ]);
  }
}

class _ReservationCard extends StatelessWidget {
  const _ReservationCard({required this.reservation});
  final StockReservation reservation;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final r = reservation;
    return AppCard(
      color: context.colors.successSoft,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const IconTile(icon: AppIcons.packageCheck, tone: Tone.success, size: 36),
          const SizedBox(width: Space.x2),
          Expanded(child: Text(l.stockReserved, style: context.text.titleSmall)),
          StatusBadge(label: r.exact ? l.stockExact : l.stockSubstitute, tone: r.exact ? Tone.success : Tone.warning),
        ]),
        const SizedBox(height: Space.x2),
        Text('${r.medicineName} ${r.strength} — ${dosageFormLabel(l, r.dosageForm)}', style: context.text.bodyMedium),
        Text('${l.stockReservedQty(r.quantity)} · ${l.stockExpiry('${r.expiryMonth}/${r.expiryYear}')}',
            style: context.text.bodySmall),
        if (r.substitutionNote.isNotEmpty) ...[
          const SizedBox(height: Space.x1),
          Text(r.substitutionNote, style: context.text.bodySmall),
        ],
      ]),
    );
  }
}

class _CandidateCard extends StatelessWidget {
  const _CandidateCard({required this.candidate, required this.onReserve});
  final StockCandidate candidate;
  final VoidCallback? onReserve;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = candidate;
    Widget chip(String text, Tone tone) {
      final t = toneColors(context, tone);
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.x2, vertical: 2),
        decoration: BoxDecoration(color: t.bg, borderRadius: BorderRadius.circular(Radii.pill)),
        child: Text(text, style: context.text.labelSmall?.copyWith(color: t.fg)),
      );
    }

    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text('${c.medicineName} ${c.strength} — ${dosageFormLabel(l, c.dosageForm)}', style: context.text.titleSmall),
          ),
          StatusBadge(label: c.exact ? l.stockExact : l.stockSubstitute, tone: c.exact ? Tone.success : Tone.warning),
        ]),
        const SizedBox(height: Space.x1),
        Text(
          [c.facilityName, l.stockFree(c.freeQuantity), l.stockExpiry('${c.expiryMonth}/${c.expiryYear}')].join(' · '),
          style: context.text.bodySmall,
        ),
        const SizedBox(height: Space.x2),
        Wrap(spacing: Space.x1, runSpacing: Space.x1, children: [
          for (final r in c.reasons) chip(r, Tone.success),
          for (final d in c.differences) chip(d, Tone.warning),
        ]),
        if (onReserve != null) ...[
          const SizedBox(height: Space.x3),
          c.exact
              ? PrimaryButton(label: l.stockReserve, icon: AppIcons.packageCheck, onPressed: onReserve)
              : SecondaryButton(label: l.stockReserve, icon: AppIcons.packageCheck, onPressed: onReserve),
        ],
      ]),
    );
  }
}

/// Quantity (1..max) and, for a substitute, the pharmacist's written reason.
class _ReserveSheet extends StatefulWidget {
  const _ReserveSheet({required this.candidate, required this.max, required this.initial});
  final StockCandidate candidate;
  final int max;
  final int initial;

  @override
  State<_ReserveSheet> createState() => _ReserveSheetState();
}

class _ReserveSheetState extends State<_ReserveSheet> {
  late int _qty = widget.initial;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final substitute = !widget.candidate.exact;
    final ok = _qty >= 1 && _qty <= widget.max && (!substitute || _note.text.trim().length >= 10);
    return Padding(
      padding: EdgeInsets.only(
        left: Space.screen,
        right: Space.screen,
        bottom: MediaQuery.viewInsetsOf(context).bottom + Space.x5,
      ),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.stockReserve, style: context.text.titleLarge),
        const SizedBox(height: Space.x1),
        Text('${widget.candidate.medicineName} ${widget.candidate.strength}', style: context.text.bodyMedium),
        const SizedBox(height: Space.x4),
        Text(l.stockReserveQty, style: context.text.labelLarge),
        const SizedBox(height: Space.x2),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton.outlined(
            tooltip: '−',
            onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
            icon: const Icon(AppIcons.remove),
          ),
          SizedBox(
            width: 72,
            child: Text('$_qty', textAlign: TextAlign.center, style: context.text.headlineSmall),
          ),
          IconButton.outlined(
            tooltip: '+',
            onPressed: _qty < widget.max ? () => setState(() => _qty++) : null,
            icon: const Icon(AppIcons.add),
          ),
        ]),
        if (substitute) ...[
          const SizedBox(height: Space.x4),
          InfoBanner(text: widget.candidate.differences.join('، '), tone: Tone.warning, icon: AppIcons.alert),
          const SizedBox(height: Space.x3),
          AppTextField(
            label: l.stockSubstituteReason,
            hint: l.stockSubstituteHint,
            controller: _note,
            maxLines: 3,
            maxLength: 500,
            onChanged: (_) => setState(() {}),
          ),
        ],
        const SizedBox(height: Space.x4),
        PrimaryButton(
          label: l.stockReserve,
          tone: substitute ? c.warning : null,
          onPressed: ok ? () => Navigator.pop(context, (_qty, substitute ? _note.text.trim() : null)) : null,
        ),
      ]),
    );
  }
}
