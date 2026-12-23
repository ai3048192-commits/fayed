import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/states.dart';

// Facility tools for pharmacist / charity staff: the facility's own stock and
// an activity report. The server limits both to the caller's facility
// (staff_inventory / staff_facility_report, migration 20261222400000).

int _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
String _str(Object? v) => v == null ? '' : '$v';
Map<String, dynamic> _map(Object? v) => v is Map ? Map<String, dynamic>.from(v) : const {};

final facilityInventoryProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>(
  (ref, view) => ref.watch(requestRepoProvider).facilityInventory(view: view),
);

final facilityReportProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, int>(
  (ref, days) => ref.watch(requestRepoProvider).facilityReport(days: days),
);

/// The facility's stock: per donation, boxes free / reserved for a request /
/// already handed over, with expiry.
class StaffInventoryScreen extends ConsumerStatefulWidget {
  const StaffInventoryScreen({super.key});

  @override
  ConsumerState<StaffInventoryScreen> createState() => _StaffInventoryScreenState();
}

class _StaffInventoryScreenState extends ConsumerState<StaffInventoryScreen> {
  String _view = 'available';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final views = {
      'available': l.invViewAvailable,
      'incoming': l.invViewIncoming,
      'expiring': l.invViewExpiring,
      'all': l.invViewAll,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l.invScreenTitle)),
      body: Column(children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.x3, Space.screen, 0),
          child: SegmentedButton<String>(
            segments: [for (final e in views.entries) ButtonSegment(value: e.key, label: Text(e.value))],
            selected: {_view},
            onSelectionChanged: (s) => setState(() => _view = s.first),
          ),
        ),
        Expanded(
          child: AsyncView(
            value: ref.watch(facilityInventoryProvider(_view)),
            onRetry: () => ref.invalidate(facilityInventoryProvider(_view)),
            data: (inv) {
              final items = (inv['items'] as List? ?? const []).map(_map).toList();
              final t = _map(inv['totals']);
              return RefreshIndicator(
                onRefresh: () async => ref.invalidate(facilityInventoryProvider(_view)),
                child: ListView(
                  padding: const EdgeInsets.all(Space.screen),
                  children: [
                    GridView(
                      // Fixed tile height: tiles no longer grow with the screen width (tablets).
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: Space.gap,
                        crossAxisSpacing: Space.gap,
                        mainAxisExtent: 92,
                      ),
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        StatTile(label: l.invFree, value: '${_int(t['free'])}', tone: Tone.success),
                        StatTile(label: l.invReserved, value: '${_int(t['reserved'])}', tone: Tone.primary),
                        StatTile(label: l.invExpiringSoon, value: '${_int(t['expiring'])}', tone: Tone.warning),
                      ],
                    ),
                    const SizedBox(height: Space.section),
                    if (items.isEmpty)
                      EmptyState(icon: AppIcons.package, title: l.invEmpty, body: l.invEmptyBody)
                    else
                      for (final it in items) ...[
                        _StockItemCard(item: it),
                        const SizedBox(height: Space.gap),
                      ],
                  ],
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _StockItemCard extends StatelessWidget {
  const _StockItemCard({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final months = _int(item['months_left']);
    final expired = item['expired'] == true;
    final tone = expired ? Tone.error : (months < 3 ? Tone.warning : Tone.info);
    final title = [_str(item['medicine_name']), _str(item['strength'])].where((s) => s.isNotEmpty).join(' ');
    return AppCard(
      onTap: () => context.push('/review/donation/${_str(item['donation_id'])}'),
      child: Row(children: [
        IconTile(icon: AppIcons.pill, tone: tone),
        const SizedBox(width: Space.x3),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: context.text.titleMedium),
            Text('${l.expiry}: ${_int(item['expiry_month'])}/${_int(item['expiry_year'])}', style: context.text.bodySmall),
            Text(
              '${l.invFree}: ${_int(item['free'])} • ${l.invReserved}: ${_int(item['reserved'])} • '
              '${l.invHandedOver}: ${_int(item['consumed'])}',
              style: context.text.bodySmall,
            ),
          ]),
        ),
        if (expired)
          StatusBadge(label: l.invExpired, tone: Tone.error)
        else if (months < 3)
          StatusBadge(label: l.remindersMonthsLeft(months < 0 ? 0 : months), tone: Tone.warning),
      ]),
    );
  }
}

/// Activity of the staff member's facility over 7 / 30 / 90 days.
class StaffReportScreen extends ConsumerStatefulWidget {
  const StaffReportScreen({super.key});

  @override
  ConsumerState<StaffReportScreen> createState() => _StaffReportScreenState();
}

class _StaffReportScreenState extends ConsumerState<StaffReportScreen> {
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.staffReportTitle)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.x3, Space.screen, 0),
          child: SegmentedButton<int>(
            segments: [for (final d in const [7, 30, 90]) ButtonSegment(value: d, label: Text('$d ${l.staffReportDays}'))],
            selected: {_days},
            onSelectionChanged: (s) => setState(() => _days = s.first),
          ),
        ),
        Expanded(
          child: AsyncView(
            value: ref.watch(facilityReportProvider(_days)),
            onRetry: () => ref.invalidate(facilityReportProvider(_days)),
            data: (r) {
              final don = _map(r['donations']);
              final req = _map(r['requests']);
              final hand = _map(r['handovers']);
              final stock = _map(r['stock']);
              final inv = _map(r['inventory']);
              final tiles = <(String, String, Tone)>[
                (l.staffReportDonations, '${_int(don['received'])}', Tone.success),
                (l.staffReportRequests, '${_int(req['received'])}', Tone.info),
                (l.staffReportOpenNow, '${_int(req['open_now'])}', Tone.warning),
                (l.staffReportHandovers, '${_int(hand['count'])}', Tone.primary),
                (l.staffReportBoxes, '${_int(stock['boxes_handed_over'])}', Tone.success),
                (l.staffReportAvgHours, _str(hand['avg_hours_from_request']), Tone.info),
                (l.staffReportSubstitutes, '${_int(stock['substitutes_approved'])}', Tone.warning),
                (l.staffReportReleased, '${_int(stock['reservations_released'])}', Tone.info),
                (l.invFree, '${_int(inv['free'])}', Tone.success),
                (l.invReserved, '${_int(inv['reserved'])}', Tone.primary),
              ];
              return RefreshIndicator(
                onRefresh: () async => ref.invalidate(facilityReportProvider(_days)),
                child: GridView(
                  padding: const EdgeInsets.all(Space.screen),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: Space.gap,
                    crossAxisSpacing: Space.gap,
                    mainAxisExtent: 106,
                  ),
                  children: [for (final (label, value, tone) in tiles) StatTile(label: label, value: value, tone: tone)],
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
