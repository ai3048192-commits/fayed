import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/content_models.dart';
import '../../domain/enums.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/feedback.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/states.dart';
import '../info/info_screens.dart';

final _statsProvider = FutureProvider.autoDispose<Map<String, int>>((ref) async {
  final r = await ref.watch(supabaseProvider).rpc('admin_stats');
  return Map<String, dynamic>.from(r as Map).map((k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0));
});

String _roleName(BuildContext context, String role) {
  final r = UserRole.parse(role);
  return r == null ? role : roleLabel(context.l10n, r);
}

Future<void> _run(BuildContext context, Future<void> Function() action, {bool pop = false}) async {
  try {
    await action();
    if (!context.mounted) return;
    showToast(context, context.l10n.actionDone);
    if (pop) context.pop();
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

// -------------------------------------------------------------------- hub
class AdminManageScreen extends ConsumerWidget {
  const AdminManageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final stats = ref.watch(_statsProvider).value ?? const {};
    Widget tile(IconData icon, String title, String subtitle, String route) => Padding(
          padding: const EdgeInsets.only(bottom: Space.gap),
          child: ActionTile(icon: icon, title: title, subtitle: subtitle, onTap: () => context.push(route)),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l.adminManageTitle)),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(_statsProvider),
        child: ListView(
          padding: const EdgeInsets.all(Space.screen),
          children: [
            Row(children: [
              Expanded(child: StatTile(label: l.adminStatFeedback, value: '${stats['open_feedback'] ?? 0}', tone: Tone.warning)),
              const SizedBox(width: Space.gap),
              Expanded(child: StatTile(label: l.adminStatBanRequests, value: '${stats['pending_bans'] ?? 0}', tone: Tone.error)),
              const SizedBox(width: Space.gap),
              Expanded(child: StatTile(label: l.adminStatBanned, value: '${stats['banned_emails'] ?? 0}')),
            ]),
            const SizedBox(height: Space.section),
            tile(AppIcons.message, l.feedbackTitle, l.adminFeedbackHint, '/admin/feedback'),
            tile(AppIcons.ban, l.adminBansTitle, l.adminBansHint, '/admin/bans'),
            tile(AppIcons.file, l.adminPagesTitle, l.adminPagesHint, '/admin/pages'),
            tile(AppIcons.help, l.infoFaq, l.adminHelpHint, '/admin/help/faq'),
            tile(AppIcons.book, l.infoGuide, l.adminHelpHint, '/admin/help/guide'),
            tile(AppIcons.phone, l.infoContact, l.adminContactHint, '/admin/contact'),
            tile(AppIcons.mapPin, l.infoLocations, l.adminLocationsHint, '/admin/locations'),
            tile(AppIcons.dashboard, l.adminTitle, l.adminReviewHint, '/admin'),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ pages
final _pagesProvider = StreamProvider.autoDispose<List<AppPage>>((ref) => ref.watch(contentRepoProvider).pages());

class AdminPagesScreen extends ConsumerWidget {
  const AdminPagesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final pages = ref.watch(_pagesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.adminPagesTitle)),
      body: AsyncView(
        value: pages,
        data: (list) {
          final bySlug = {for (final p in list) p.slug: p};
          return ListView(
            padding: const EdgeInsets.all(Space.screen),
            children: [
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(children: [
                  for (final slug in AppPage.slugs)
                    InfoRowTile(
                      icon: AppIcons.edit,
                      label: bySlug[slug]?.titleAr ?? pageFallbackTitle(l, slug),
                      subtitle: bySlug[slug]?.updatedAt == null
                          ? null
                          : l.infoUpdatedAt(formatDate(context, bySlug[slug]!.updatedAt)),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => _PageEditScreen(
                          page: bySlug[slug] ?? AppPage(slug: slug, titleAr: pageFallbackTitle(l, slug), bodyAr: ''),
                        ),
                      )),
                    ),
                ]),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PageEditScreen extends ConsumerStatefulWidget {
  const _PageEditScreen({required this.page});
  final AppPage page;

  @override
  ConsumerState<_PageEditScreen> createState() => _PageEditScreenState();
}

class _PageEditScreenState extends ConsumerState<_PageEditScreen> {
  late final _titleAr = TextEditingController(text: widget.page.titleAr);
  late final _bodyAr = TextEditingController(text: widget.page.bodyAr);
  late final _titleEn = TextEditingController(text: widget.page.titleEn);
  late final _bodyEn = TextEditingController(text: widget.page.bodyEn);
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_titleAr, _bodyAr, _titleEn, _bodyEn]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.adminEditPage)),
      body: ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          AppTextField(label: l.adminTitleAr, controller: _titleAr, maxLength: 120),
          const SizedBox(height: Space.x3),
          AppTextField(label: l.adminBodyAr, controller: _bodyAr, maxLines: 14, maxLength: 20000),
          const SizedBox(height: Space.x3),
          AppTextField(label: l.adminTitleEn, controller: _titleEn, maxLength: 120, optional: true, textDirection: TextDirection.ltr),
          const SizedBox(height: Space.x3),
          AppTextField(
            label: l.adminBodyEn,
            controller: _bodyEn,
            maxLines: 10,
            maxLength: 20000,
            optional: true,
            textDirection: TextDirection.ltr,
          ),
          const SizedBox(height: Space.x5),
          PrimaryButton(
            label: l.commonSave,
            loading: _busy,
            onPressed: () async {
              setState(() => _busy = true);
              await _run(
                context,
                () => ref.read(contentRepoProvider).savePage(AppPage(
                      slug: widget.page.slug,
                      titleAr: _titleAr.text,
                      bodyAr: _bodyAr.text,
                      titleEn: _titleEn.text,
                      bodyEn: _bodyEn.text,
                    )),
                pop: true,
              );
              if (mounted) setState(() => _busy = false);
            },
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ FAQ / guide
class AdminHelpScreen extends ConsumerWidget {
  const AdminHelpScreen({super.key, required this.kind});
  final String kind;

  void _edit(BuildContext context, HelpItem item) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => _HelpEditScreen(item: item)),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final items = ref.watch(helpItemsProvider(kind));
    return Scaffold(
      appBar: AppBar(title: Text(kind == 'guide' ? l.infoGuide : l.infoFaq)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          final next = ((items.value?.lastOrNull?.sortOrder ?? 0) + 10).clamp(0, 10000);
          _edit(context, HelpItem(id: '', kind: kind, titleAr: '', bodyAr: '', sortOrder: next));
        },
        icon: const Icon(AppIcons.add),
        label: Text(l.adminAdd),
      ),
      body: AsyncView(
        value: items,
        data: (list) => list.isEmpty
            ? EmptyState(icon: AppIcons.help, title: l.infoNothingYet, body: '')
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(Space.screen, Space.screen, Space.screen, 96),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: Space.gap),
                itemBuilder: (_, i) {
                  final h = list[i];
                  return AppCard(
                    onTap: () => _edit(context, h),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(h.titleAr, style: context.text.titleSmall),
                          Text(h.bodyAr, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.text.bodySmall),
                        ]),
                      ),
                      if (!h.published) StatusBadge(label: l.adminHidden, tone: Tone.neutral),
                      IconButton(
                        tooltip: l.adminDelete,
                        icon: Icon(AppIcons.trash, color: context.colors.error),
                        onPressed: () async {
                          if (await confirmDialog(context, title: l.adminDelete, body: h.titleAr, destructive: true) &&
                              context.mounted) {
                            await _run(context, () => ref.read(contentRepoProvider).deleteHelpItem(h.id));
                          }
                        },
                      ),
                    ]),
                  );
                },
              ),
      ),
    );
  }
}

class _HelpEditScreen extends ConsumerStatefulWidget {
  const _HelpEditScreen({required this.item});
  final HelpItem item;

  @override
  ConsumerState<_HelpEditScreen> createState() => _HelpEditScreenState();
}

class _HelpEditScreenState extends ConsumerState<_HelpEditScreen> {
  late final _titleAr = TextEditingController(text: widget.item.titleAr);
  late final _bodyAr = TextEditingController(text: widget.item.bodyAr);
  late final _titleEn = TextEditingController(text: widget.item.titleEn);
  late final _bodyEn = TextEditingController(text: widget.item.bodyEn);
  late final _order = TextEditingController(text: '${widget.item.sortOrder}');
  late bool _published = widget.item.published;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_titleAr, _bodyAr, _titleEn, _bodyEn, _order]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isFaq = widget.item.kind == 'faq';
    return Scaffold(
      appBar: AppBar(title: Text(widget.item.id.isEmpty ? l.adminAdd : l.adminEdit)),
      body: ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          AppTextField(label: isFaq ? l.adminQuestionAr : l.adminTitleAr, controller: _titleAr, maxLength: 200),
          const SizedBox(height: Space.x3),
          AppTextField(label: isFaq ? l.adminAnswerAr : l.adminBodyAr, controller: _bodyAr, maxLines: 6, maxLength: 4000),
          const SizedBox(height: Space.x3),
          AppTextField(
            label: isFaq ? l.adminQuestionEn : l.adminTitleEn,
            controller: _titleEn,
            maxLength: 200,
            optional: true,
            textDirection: TextDirection.ltr,
          ),
          const SizedBox(height: Space.x3),
          AppTextField(
            label: isFaq ? l.adminAnswerEn : l.adminBodyEn,
            controller: _bodyEn,
            maxLines: 5,
            maxLength: 4000,
            optional: true,
            textDirection: TextDirection.ltr,
          ),
          const SizedBox(height: Space.x3),
          AppTextField(label: l.adminSortOrder, controller: _order, keyboardType: TextInputType.number),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.adminPublished),
            value: _published,
            onChanged: (v) => setState(() => _published = v),
          ),
          const SizedBox(height: Space.x4),
          PrimaryButton(
            label: l.commonSave,
            loading: _busy,
            onPressed: () async {
              setState(() => _busy = true);
              await _run(
                context,
                () => ref.read(contentRepoProvider).saveHelpItem(HelpItem(
                      id: widget.item.id,
                      kind: widget.item.kind,
                      titleAr: _titleAr.text,
                      bodyAr: _bodyAr.text,
                      titleEn: _titleEn.text,
                      bodyEn: _bodyEn.text,
                      sortOrder: int.tryParse(_order.text.trim()) ?? 0,
                      published: _published,
                    )),
                pop: true,
              );
              if (mounted) setState(() => _busy = false);
            },
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- contact
class AdminContactScreen extends ConsumerStatefulWidget {
  const AdminContactScreen({super.key});

  @override
  ConsumerState<AdminContactScreen> createState() => _AdminContactScreenState();
}

class _AdminContactScreenState extends ConsumerState<AdminContactScreen> {
  final _c = {
    for (final k in ['email', 'phone', 'whatsapp', 'addressAr', 'addressEn', 'hoursAr', 'hoursEn', 'website', 'facebook'])
      k: TextEditingController(),
  };
  bool _loaded = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(ContactInfo i) {
    _c['email']!.text = i.email;
    _c['phone']!.text = i.phone;
    _c['whatsapp']!.text = i.whatsapp;
    _c['addressAr']!.text = i.addressAr;
    _c['addressEn']!.text = i.addressEn;
    _c['hoursAr']!.text = i.hoursAr;
    _c['hoursEn']!.text = i.hoursEn;
    _c['website']!.text = i.website;
    _c['facebook']!.text = i.facebook;
    _loaded = true;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final info = ref.watch(contactInfoProvider);
    if (!_loaded && info.hasValue) _fill(info.value!);
    Widget field(String key, String label, {TextInputType? type, bool ltr = false}) => Padding(
          padding: const EdgeInsets.only(bottom: Space.x3),
          child: AppTextField(
            label: label,
            controller: _c[key],
            keyboardType: type,
            optional: true,
            textDirection: ltr ? TextDirection.ltr : null,
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l.infoContact)),
      body: !_loaded
          ? const SkeletonList(count: 4)
          : ListView(
              padding: const EdgeInsets.all(Space.screen),
              children: [
                field('phone', l.infoCall, type: TextInputType.phone, ltr: true),
                field('whatsapp', l.infoWhatsapp, type: TextInputType.phone, ltr: true),
                field('email', l.authEmail, type: TextInputType.emailAddress, ltr: true),
                field('website', '${l.infoWebsite} (https://...)', type: TextInputType.url, ltr: true),
                field('facebook', 'Facebook (https://...)', type: TextInputType.url, ltr: true),
                field('addressAr', '${l.infoAddress} (ع)'),
                field('addressEn', '${l.infoAddress} (EN)', ltr: true),
                field('hoursAr', '${l.infoWorkingHours} (ع)'),
                field('hoursEn', '${l.infoWorkingHours} (EN)', ltr: true),
                const SizedBox(height: Space.x3),
                PrimaryButton(
                  label: l.commonSave,
                  loading: _busy,
                  onPressed: () async {
                    setState(() => _busy = true);
                    await _run(
                      context,
                      () => ref.read(contentRepoProvider).saveContact(ContactInfo(
                            email: _c['email']!.text,
                            phone: _c['phone']!.text,
                            whatsapp: _c['whatsapp']!.text,
                            addressAr: _c['addressAr']!.text,
                            addressEn: _c['addressEn']!.text,
                            hoursAr: _c['hoursAr']!.text,
                            hoursEn: _c['hoursEn']!.text,
                            website: _c['website']!.text,
                            facebook: _c['facebook']!.text,
                          )),
                    );
                    if (mounted) setState(() => _busy = false);
                  },
                ),
              ],
            ),
    );
  }
}

// --------------------------------------------------------------- feedback
final _adminFeedbackProvider = StreamProvider.autoDispose.family<List<FeedbackItem>, FeedbackStatus?>(
  (ref, status) => ref.watch(feedbackRepoProvider).all(status: status),
);

class AdminFeedbackScreen extends ConsumerStatefulWidget {
  const AdminFeedbackScreen({super.key});

  @override
  ConsumerState<AdminFeedbackScreen> createState() => _AdminFeedbackScreenState();
}

class _AdminFeedbackScreenState extends ConsumerState<AdminFeedbackScreen> {
  FeedbackStatus? _status = FeedbackStatus.open;

  Future<void> _reply(FeedbackItem f) async {
    final l = context.l10n;
    final reply = TextEditingController(text: f.adminReply);
    var status = f.status == FeedbackStatus.open ? FeedbackStatus.closed : f.status;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, MediaQuery.viewInsetsOf(ctx).bottom + Space.x5),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(f.subject, style: ctx.text.titleLarge),
              const SizedBox(height: Space.x2),
              Text(f.message, style: ctx.text.bodyMedium),
              const SizedBox(height: Space.x4),
              SegmentedButton<FeedbackStatus>(
                segments: [
                  for (final s in FeedbackStatus.values) ButtonSegment(value: s, label: Text(feedbackStatusLabel(l, s))),
                ],
                selected: {status},
                onSelectionChanged: (s) => setSheet(() => status = s.first),
              ),
              const SizedBox(height: Space.x4),
              AppTextField(label: l.feedbackAdminReply, controller: reply, maxLines: 5, maxLength: 2000, optional: true),
              const SizedBox(height: Space.x4),
              PrimaryButton(
                label: l.commonSave,
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _run(context, () => ref.read(feedbackRepoProvider).reply(f.id, status, reply.text));
                },
              ),
            ]),
          ),
        ),
      ),
    );
    reply.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final items = ref.watch(_adminFeedbackProvider(_status));
    return Scaffold(
      appBar: AppBar(title: Text(l.feedbackTitle)),
      body: Column(children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Space.screen, vertical: Space.x2),
          child: Row(children: [
            for (final s in [null, ...FeedbackStatus.values]) ...[
              ChoiceChip(
                label: Text(s == null ? l.adminAll : feedbackStatusLabel(l, s)),
                selected: _status == s,
                onSelected: (_) => setState(() => _status = s),
              ),
              const SizedBox(width: Space.x2),
            ],
          ]),
        ),
        Expanded(
          child: AsyncView(
            value: items,
            data: (list) => list.isEmpty
                ? EmptyState(icon: AppIcons.inbox, title: l.feedbackNone, body: '')
                : ListView.separated(
                    padding: const EdgeInsets.all(Space.screen),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Space.gap),
                    itemBuilder: (_, i) => FeedbackCard(item: list[i], onTap: () => _reply(list[i])),
                  ),
          ),
        ),
      ]),
    );
  }
}

// ------------------------------------------------------------------- bans
final _banRequestsProvider = FutureProvider.autoDispose<List<BanRequest>>(
  (ref) => ref.watch(banRepoProvider).requests(),
);
final _bannedProvider = FutureProvider.autoDispose<List<BannedEmail>>((ref) => ref.watch(banRepoProvider).banned());

class AdminBansScreen extends ConsumerStatefulWidget {
  const AdminBansScreen({super.key});

  @override
  ConsumerState<AdminBansScreen> createState() => _AdminBansScreenState();
}

class _AdminBansScreenState extends ConsumerState<AdminBansScreen> {
  final _query = TextEditingController();
  List<AdminUserRow>? _users;
  bool _searching = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _refresh() {
    ref.invalidate(_banRequestsProvider);
    ref.invalidate(_bannedProvider);
    ref.invalidate(_statsProvider);
  }

  Future<void> _search() async {
    setState(() => _searching = true);
    try {
      final r = await ref.read(banRepoProvider).searchUsers(_query.text);
      if (mounted) setState(() => _users = r);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _decide(BanRequest b, bool approve) async {
    final l = context.l10n;
    final note = await textInputSheet(
      context,
      title: approve ? l.adminBanApprove : l.adminBanReject,
      hint: l.actionReasonHint,
      submitLabel: l.commonConfirm,
      minLength: 0,
      destructive: approve,
    );
    if (note == null || !mounted) return;
    await _run(context, () => ref.read(banRepoProvider).decide(b.id, approve: approve, note: note));
    _refresh();
  }

  Future<void> _ban(AdminUserRow u) async {
    final l = context.l10n;
    final reason = await textInputSheet(
      context,
      title: '${l.adminBanUser}: ${u.displayName}',
      hint: l.actionReasonHint,
      submitLabel: l.adminBanUser,
      minLength: 3,
      destructive: true,
    );
    if (reason == null || !mounted) return;
    await _run(context, () => ref.read(banRepoProvider).banUser(u.id, reason));
    _refresh();
    await _search();
  }

  Future<void> _unban(BannedEmail b) async {
    final l = context.l10n;
    final reason = await textInputSheet(
      context,
      title: '${l.adminUnban}: ${b.email}',
      hint: l.actionReasonHint,
      submitLabel: l.adminUnban,
      minLength: 3,
    );
    if (reason == null || !mounted) return;
    await _run(context, () => ref.read(banRepoProvider).unban(b.email, reason));
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.adminBansTitle),
          bottom: TabBar(tabs: [
            Tab(text: l.adminBanRequests),
            Tab(text: l.adminBannedEmails),
            Tab(text: l.adminUsers),
          ]),
        ),
        body: TabBarView(children: [
          // ---- requests from doctors / pharmacists
          AsyncView(
            value: ref.watch(_banRequestsProvider),
            onRetry: _refresh,
            data: (list) => list.isEmpty
                ? EmptyState(icon: AppIcons.success, title: l.adminNoPending, body: '')
                : ListView.separated(
                    padding: const EdgeInsets.all(Space.screen),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Space.gap),
                    itemBuilder: (_, i) {
                      final b = list[i];
                      return AppCard(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Text('${b.userName} • ${_roleName(context, b.userRole)}', style: context.text.titleMedium),
                          Text(b.userEmail, textDirection: TextDirection.ltr, style: context.text.bodySmall),
                          const SizedBox(height: Space.x2),
                          Text(l.adminBanRequestedBy('${b.requesterName} (${_roleName(context, b.requesterRole)})'),
                              style: context.text.bodySmall),
                          const SizedBox(height: Space.x1),
                          Text(b.reason, style: context.text.bodyMedium),
                          if (b.refId.isNotEmpty)
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: TextButton(
                                onPressed: () => context.push(
                                  b.refType == 'donation' ? '/review/donation/${b.refId}' : '/review/request/${b.refId}',
                                ),
                                child: Text(l.adminOpenReference),
                              ),
                            ),
                          Text(formatDate(context, b.createdAt), style: context.text.bodySmall),
                          const SizedBox(height: Space.x3),
                          Row(children: [
                            Expanded(
                              child: PrimaryButton(
                                label: l.adminBanApprove,
                                tone: context.colors.error,
                                onPressed: () => _decide(b, true),
                              ),
                            ),
                            const SizedBox(width: Space.gap),
                            Expanded(child: SecondaryButton(label: l.adminBanReject, onPressed: () => _decide(b, false))),
                          ]),
                        ]),
                      );
                    },
                  ),
          ),
          // ---- banned emails
          AsyncView(
            value: ref.watch(_bannedProvider),
            onRetry: _refresh,
            data: (list) => list.isEmpty
                ? EmptyState(icon: AppIcons.shieldCheck, title: l.adminNoBanned, body: '')
                : ListView.separated(
                    padding: const EdgeInsets.all(Space.screen),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Space.gap),
                    itemBuilder: (_, i) {
                      final b = list[i];
                      return AppCard(
                        child: Row(children: [
                          const IconTile(icon: AppIcons.ban, tone: Tone.error, size: 40),
                          const SizedBox(width: Space.x3),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(b.email, textDirection: TextDirection.ltr, style: context.text.titleSmall),
                              Text(b.reason, style: context.text.bodySmall),
                              Text(formatDate(context, b.createdAt), style: context.text.bodySmall),
                            ]),
                          ),
                          TextButton(onPressed: () => _unban(b), child: Text(l.adminUnban)),
                        ]),
                      );
                    },
                  ),
          ),
          // ---- search users, ban directly
          ListView(
            padding: const EdgeInsets.all(Space.screen),
            children: [
              Row(children: [
                Expanded(
                  child: AppTextField(
                    label: l.adminSearchUsers,
                    controller: _query,
                    icon: AppIcons.search,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _search(),
                  ),
                ),
                const SizedBox(width: Space.x2),
                IconButton.filled(onPressed: _searching ? null : _search, icon: const Icon(AppIcons.search)),
              ]),
              const SizedBox(height: Space.x4),
              if (_searching) const SkeletonList(count: 3, padding: EdgeInsets.zero),
              if (!_searching && _users != null && _users!.isEmpty) Text(l.searchNoResults, textAlign: TextAlign.center),
              if (!_searching)
                for (final u in _users ?? const <AdminUserRow>[]) ...[
                  AppCard(
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(u.displayName, style: context.text.titleSmall),
                          Text(u.email, textDirection: TextDirection.ltr, style: context.text.bodySmall),
                          Text('${_roleName(context, u.role)} • ${statusName(context, u.status)}', style: context.text.bodySmall),
                        ]),
                      ),
                      if (u.role != 'admin' && u.status != 'suspended')
                        TextButton(
                          onPressed: () => _ban(u),
                          child: Text(l.adminBanUser, style: TextStyle(color: context.colors.error)),
                        ),
                    ]),
                  ),
                  const SizedBox(height: Space.gap),
                ],
            ],
          ),
        ]),
      ),
    );
  }
}

String statusName(BuildContext context, String status) {
  final l = context.l10n;
  return switch (status) {
    'active' => l.adminStatusActive,
    'pending' => l.adminStatusPending,
    'suspended' => l.adminStatusSuspended,
    'rejected' => l.adminStatusRejected,
    _ => status,
  };
}

// -------------------------------------------------------------- locations
final _adminLocationsProvider = FutureProvider.autoDispose<List<FacilityLocation>>(
  (ref) => ref.watch(contentRepoProvider).locations(),
);

class AdminLocationsScreen extends ConsumerWidget {
  const AdminLocationsScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, FacilityLocation f) async {
    final l = context.l10n;
    final lat = TextEditingController(text: f.latitude?.toString() ?? '');
    final lng = TextEditingController(text: f.longitude?.toString() ?? '');
    final hours = TextEditingController(text: f.workingHours);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, MediaQuery.viewInsetsOf(ctx).bottom + Space.x5),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(f.name, style: ctx.text.titleLarge),
          Text(l.adminCoordsHint, style: ctx.text.bodySmall),
          const SizedBox(height: Space.x4),
          Row(children: [
            Expanded(
              child: AppTextField(
                label: l.adminLatitude,
                controller: lat,
                optional: true,
                textDirection: TextDirection.ltr,
                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              ),
            ),
            const SizedBox(width: Space.gap),
            Expanded(
              child: AppTextField(
                label: l.adminLongitude,
                controller: lng,
                optional: true,
                textDirection: TextDirection.ltr,
                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              ),
            ),
          ]),
          const SizedBox(height: Space.x3),
          AppTextField(label: l.infoWorkingHours, controller: hours, optional: true, maxLength: 120),
          const SizedBox(height: Space.x4),
          PrimaryButton(
            label: l.commonSave,
            onPressed: () async {
              Navigator.pop(ctx);
              await _run(
                context,
                () => ref.read(contentRepoProvider).setFacilityLocation(
                      f.id,
                      lat: double.tryParse(lat.text.trim()),
                      lng: double.tryParse(lng.text.trim()),
                      hours: hours.text,
                    ),
              );
              ref.invalidate(_adminLocationsProvider);
            },
          ),
        ]),
      ),
    );
    lat.dispose();
    lng.dispose();
    hours.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.infoLocations)),
      body: AsyncView(
        value: ref.watch(_adminLocationsProvider),
        onRetry: () => ref.invalidate(_adminLocationsProvider),
        data: (list) => list.isEmpty
            ? EmptyState(icon: AppIcons.mapPin, title: l.infoNoLocations, body: '')
            : ListView.separated(
                padding: const EdgeInsets.all(Space.screen),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: Space.gap),
                itemBuilder: (_, i) {
                  final f = list[i];
                  return AppCard(
                    onTap: () => _edit(context, ref, f),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(f.name, style: context.text.titleSmall),
                          Text('${f.governorate} • ${f.address}', style: context.text.bodySmall),
                          if (f.workingHours.isNotEmpty) Text(f.workingHours, style: context.text.bodySmall),
                        ]),
                      ),
                      StatusBadge(
                        label: f.hasCoords ? l.adminHasCoords : l.adminNoCoords,
                        tone: f.hasCoords ? Tone.success : Tone.warning,
                      ),
                    ]),
                  );
                },
              ),
      ),
    );
  }
}
