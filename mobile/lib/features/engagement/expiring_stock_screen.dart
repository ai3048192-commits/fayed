import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/engagement_models.dart';
import '../../domain/enums.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/states.dart';

final expiringStockProvider = FutureProvider.autoDispose.family<List<ExpiringItem>, int>(
  (ref, months) => ref.watch(engagementRepoProvider).expiringStock(months: months),
);

/// Boxes in stock (received / available, not handed out) that expire soon,
/// so they are distributed first.
class ExpiringStockScreen extends ConsumerStatefulWidget {
  const ExpiringStockScreen({super.key});

  @override
  ConsumerState<ExpiringStockScreen> createState() => _ExpiringStockScreenState();
}

class _ExpiringStockScreenState extends ConsumerState<ExpiringStockScreen> {
  int _months = 3;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final admin = ref.watch(currentUserProvider).value?.role == UserRole.admin;
    return Scaffold(
      appBar: AppBar(title: Text(l.expiringTitle)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.x3, Space.screen, 0),
          child: SegmentedButton<int>(
            segments: [
              for (final m in const [1, 3, 6]) ButtonSegment(value: m, label: Text(l.expiringWithin(m))),
            ],
            selected: {_months},
            onSelectionChanged: (s) => setState(() => _months = s.first),
          ),
        ),
        Expanded(
          child: AsyncView(
            value: ref.watch(expiringStockProvider(_months)),
            onRetry: () => ref.invalidate(expiringStockProvider(_months)),
            data: (items) => items.isEmpty
                ? EmptyState(icon: AppIcons.success, title: l.expiringEmpty, body: l.expiringEmptyBody)
                : RefreshIndicator(
                    onRefresh: () async => ref.invalidate(expiringStockProvider(_months)),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(Space.screen),
                      itemCount: items.length + 1,
                      separatorBuilder: (_, _) => const SizedBox(height: Space.gap),
                      itemBuilder: (_, i) {
                        if (i == 0) {
                          return InfoBanner(
                            text: l.expiringExplain(items.length, items.fold<int>(0, (a, b) => a + b.quantity)),
                            tone: Tone.warning,
                            icon: AppIcons.hourglass,
                          );
                        }
                        final it = items[i - 1];
                        final tone = it.monthsLeft <= 1 ? Tone.error : (it.monthsLeft <= 2 ? Tone.warning : Tone.info);
                        return AppCard(
                          onTap: () => context.push('/review/donation/${it.donationId}'),
                          child: Row(children: [
                            IconTile(icon: AppIcons.pill, tone: tone),
                            const SizedBox(width: Space.x3),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text([it.medicineName, it.strength].where((s) => s.isNotEmpty).join(' '),
                                    style: context.text.titleMedium),
                                Text('${l.quantity}: ${it.quantity} • ${l.expiry}: ${it.expiryMonth}/${it.expiryYear}',
                                    style: context.text.bodySmall),
                                if (admin) Text('${it.facilityName} • ${it.governorate}', style: context.text.bodySmall),
                                if (it.openRequests > 0)
                                  Text(l.expiringOpenRequests(it.openRequests),
                                      style: context.text.bodySmall?.copyWith(color: context.colors.success)),
                              ]),
                            ),
                            StatusBadge(
                              label: it.monthsLeft <= 0 ? l.expiringThisMonth : l.remindersMonthsLeft(it.monthsLeft),
                              tone: tone,
                            ),
                          ]),
                        );
                      },
                    ),
                  ),
          ),
        ),
      ]),
    );
  }
}
