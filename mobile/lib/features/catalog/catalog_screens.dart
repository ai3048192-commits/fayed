import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/models.dart';
import '../../domain/enums.dart';
import '../../domain/validators.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/states.dart';
import '../engagement/waitlist_screen.dart' show joinWaitlistSheet;

typedef _Query = ({String governorate, String text});

final _searchProvider = StreamProvider.autoDispose.family<List<CatalogItem>, _Query>(
  (ref, q) => ref.watch(catalogRepoProvider).watch(governorate: q.governorate, query: q.text),
);

/// Search approved, available medicines.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.standalone = false});
  final bool standalone;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _text = TextEditingController();
  Timer? _debounce;
  String _query = '';
  String _gov = '';

  @override
  void initState() {
    super.initState();
    _gov = ref.read(currentUserProvider).value?.governorate ?? '';
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => setState(() => _query = v.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isBeneficiary = ref.watch(currentUserProvider).value?.role == UserRole.beneficiary;
    final results = ref.watch(_searchProvider((governorate: _gov, text: _query)));

    return Scaffold(
      appBar: AppBar(title: Text(l.searchTitle), automaticallyImplyLeading: widget.standalone),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.screen, Space.x2, Space.screen, Space.x3),
            child: SearchField(hint: l.searchHint, controller: _text, onChanged: _onChanged, autofocus: widget.standalone),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: Space.screenPadding,
              children: [
                for (final g in ['', ...egyptGovernorates])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: Space.x2),
                    child: ChoiceChip(
                      label: Text(g.isEmpty ? l.searchAllGovernorates : g),
                      selected: _gov == g,
                      onSelected: (_) => setState(() => _gov = g),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.x2),
          Expanded(
            child: AsyncView(
              value: results,
              onRetry: () => ref.invalidate(_searchProvider),
              data: (items) {
                if (items.isEmpty) {
                  return SingleChildScrollView(
                    child: Column(children: [
                      EmptyState(
                      icon: _query.isEmpty ? AppIcons.shieldCheck : AppIcons.search,
                      title: _query.isEmpty ? l.searchEmptyCatalog : l.searchNoResults,
                      body: _query.isEmpty ? l.searchEmptyCatalogBody : l.searchNoResultsBody,
                      actionLabel: isBeneficiary ? l.searchRequestInstead : null,
                      onAction: isBeneficiary
                          ? () => context.push(Uri(path: '/request/new', queryParameters: {
                                if (_query.isNotEmpty) 'name': _query,
                              }).toString())
                          : null,
                    ),
                      if (_query.length >= 2 && isBeneficiary)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: Space.screen),
                          child: SecondaryButton(
                            label: l.waitlistNotifyMeFor(_query),
                            icon: AppIcons.bellRing,
                            onPressed: () => joinWaitlistSheet(context, ref, initialName: _query),
                          ),
                        ),
                    ]),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(Space.screen, Space.x2, Space.screen, Space.x8),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Space.gap),
                  itemBuilder: (_, i) => MedicineCard(
                    item: items[i],
                    onTap: () => context.push('/catalog/${items[i].id}'),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

final _catalogItemProvider = StreamProvider.autoDispose.family<CatalogItem?, String>(
  (ref, id) => ref.watch(catalogRepoProvider).item(id),
);

final _facilityProvider = FutureProvider.autoDispose.family<Facility?, String>(
  (ref, id) => ref.watch(facilityRepoProvider).get(id),
);

class CatalogDetailScreen extends ConsumerWidget {
  const CatalogDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final isBeneficiary = ref.watch(currentUserProvider).value?.role == UserRole.beneficiary;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.medicineDetails),
        actions: [
          IconButton(
            tooltip: l.reportProblem,
            icon: const Icon(AppIcons.flag),
            onPressed: () => context.push('/report?type=medicine&id=$id'),
          ),
        ],
      ),
      body: AsyncView(
        value: ref.watch(_catalogItemProvider(id)),
        data: (item) {
          if (item == null) {
            return EmptyState(icon: AppIcons.search, title: l.searchNoResults, body: l.searchEmptyCatalogBody);
          }
          final facility = ref.watch(_facilityProvider(item.facilityId)).value;
          return ListView(
            padding: const EdgeInsets.all(Space.screen),
            children: [
              Container(
                height: 160,
                decoration: BoxDecoration(color: c.primarySoft, borderRadius: Radii.cardR),
                child: Center(child: Icon(AppIcons.pill, size: 72, color: c.primary)),
              ),
              const SizedBox(height: Space.x5),
              Text(item.medicineName, style: context.text.headlineSmall),
              const SizedBox(height: Space.x2),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: StatusBadge(label: l.approvedByFacility, tone: Tone.success, icon: AppIcons.shieldCheck),
              ),
              const SizedBox(height: Space.x5),
              AppCard(
                child: Column(children: [
                  InfoRow(label: l.activeIngredient, value: item.activeIngredient, icon: AppIcons.pill),
                  InfoRow(label: l.strength, value: item.strength),
                  InfoRow(label: l.dosageForm, value: dosageFormLabel(l, item.dosageForm)),
                  InfoRow(label: l.category, value: item.category),
                  InfoRow(label: l.expiry, value: item.expiryLabel, icon: AppIcons.calendar),
                ]),
              ),
              const SizedBox(height: Space.x4),
              SectionHeader(title: l.availableAt),
              if (facility != null)
                FacilityCard(facility: facility)
              else
                AppCard(child: Text('${item.facilityName} • ${item.governorate}', style: context.text.titleMedium)),
              const SizedBox(height: Space.x4),
              InfoBanner(text: l.medicalDisclaimer, tone: Tone.warning, icon: AppIcons.alert),
              const SizedBox(height: Space.x6),
              if (isBeneficiary)
                PrimaryButton(
                  label: l.requestThisMedicine,
                  icon: AppIcons.heartHandshake,
                  onPressed: () => context.push(Uri(path: '/request/new', queryParameters: {'catalog': item.id}).toString()),
                ),
            ],
          );
        },
      ),
    );
  }
}
