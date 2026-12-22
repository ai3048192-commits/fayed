import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/content_models.dart';
import '../../domain/validators.dart';
import '../../l10n/app_localizations.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/brand.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/feedback.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/states.dart';

String _lang(BuildContext context) => Localizations.localeOf(context).languageCode;

Future<void> openExternal(BuildContext context, Uri uri) async {
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) showToast(context, context.l10n.infoCannotOpen, error: true);
  } catch (_) {
    if (context.mounted) showToast(context, context.l10n.infoCannotOpen, error: true);
  }
}

class InfoRowTile extends StatelessWidget {
  const InfoRowTile({super.key, required this.icon, required this.label, required this.onTap, this.subtitle});
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        minTileHeight: Touch.min + 8,
        leading: Icon(icon, color: context.colors.primary),
        title: Text(label, style: context.text.bodyLarge),
        subtitle: subtitle == null ? null : Text(subtitle!, style: context.text.bodySmall),
        trailing: Icon(AppIcons.forward(context), size: IconSizes.m),
        onTap: onTap,
      );
}

/// Title shown for a page slug when the database has no row yet.
String pageFallbackTitle(AppLocalizations l, String slug) => switch (slug) {
      'about_us' => l.infoAboutUs,
      'about_app' => l.aboutTitle,
      'privacy' => l.legalPrivacy,
      'security' => l.infoSecurity,
      'medical' => l.legalMedical,
      'transparency' => l.infoTransparency,
      'team' => l.infoTeam,
      'donation_policy' => l.infoDonationPolicy,
      _ => l.legalTerms,
    };

String _pageFallbackBody(AppLocalizations l, String slug) => switch (slug) {
      'about_us' || 'about_app' => '${l.aboutBody}\n\n${l.aboutNotPharmacy}',
      'privacy' => l.legalPrivacyBody,
      'security' => l.infoSecurityBody,
      'medical' => l.legalMedicalBody,
      'transparency' => l.infoTransparencyFallback,
      'team' => l.infoTeamFallback,
      'donation_policy' => l.infoDonationPolicyFallback,
      _ => l.legalTermsBody,
    };

// --------------------------------------------------------------- info hub
/// Every information page, reachable before and after sign-in.
class InfoHubScreen extends ConsumerWidget {
  const InfoHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final signedIn = ref.watch(currentUidProvider) != null;
    return Scaffold(
      appBar: AppBar(title: Text(l.infoHubTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          const BrandMark(size: 64),
          const SizedBox(height: Space.x2),
          Text(l.tagline, style: context.text.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: Space.section),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              InfoRowTile(icon: AppIcons.users, label: l.infoAboutUs, onTap: () => context.push('/page/about_us')),
              InfoRowTile(icon: AppIcons.heartHandshake, label: l.infoTeam, onTap: () => context.push('/page/team')),
              InfoRowTile(icon: AppIcons.info, label: l.aboutTitle, onTap: () => context.push('/about')),
              InfoRowTile(icon: AppIcons.book, label: l.infoGuide, onTap: () => context.push('/guide')),
              InfoRowTile(icon: AppIcons.help, label: l.infoFaq, onTap: () => context.push('/faq')),
              InfoRowTile(icon: AppIcons.mapPin, label: l.infoLocations, onTap: () => context.push('/locations')),
              InfoRowTile(icon: AppIcons.shieldCheck, label: l.infoPrivacySecurity, onTap: () => context.push('/privacy')),
              InfoRowTile(icon: AppIcons.listChecks, label: l.infoTransparency, onTap: () => context.push('/page/transparency')),
              InfoRowTile(icon: AppIcons.packageCheck, label: l.infoDonationPolicy, onTap: () => context.push('/page/donation_policy')),
            ]),
          ),
          const SizedBox(height: Space.section),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              InfoRowTile(icon: AppIcons.phone, label: l.infoContact, onTap: () => context.push('/contact')),
              InfoRowTile(icon: AppIcons.message, label: l.feedbackTitle, onTap: () => context.push('/feedback')),
            ]),
          ),
          if (!signedIn) ...[
            const SizedBox(height: Space.section),
            PrimaryButton(label: l.authLogin, icon: AppIcons.login, onPressed: () => context.go('/login')),
            const SizedBox(height: Space.gap),
            SecondaryButton(label: l.authCreateAccount, onPressed: () => context.push('/register')),
          ],
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------- page
/// An admin-editable page (about us, about the app, privacy, security, ...).
class ContentPageScreen extends ConsumerWidget {
  const ContentPageScreen({super.key, required this.slug, this.header});
  final String slug;

  /// Optional widget above the text (e.g. the logo on "about").
  final Widget? header;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final page = ref.watch(pageProvider(slug));
    final title = page.value?.title(_lang(context)) ?? pageFallbackTitle(l, slug);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: page.isLoading && !page.hasValue
          ? const SkeletonList(count: 3)
          : ContentPageBody(slug: slug, page: page.value, header: header),
    );
  }
}

class ContentPageBody extends StatelessWidget {
  const ContentPageBody({super.key, required this.slug, required this.page, this.header, this.footer = const []});
  final String slug;
  final AppPage? page;
  final Widget? header;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final lang = _lang(context);
    final body = page?.body(lang).trim();
    return ListView(
      padding: const EdgeInsets.all(Space.screen),
      children: [
        ?header,
        SelectableText(body == null || body.isEmpty ? _pageFallbackBody(l, slug) : body, style: context.text.bodyLarge),
        if (page?.updatedAt != null) ...[
          const SizedBox(height: Space.x4),
          Text(l.infoUpdatedAt(formatDate(context, page!.updatedAt)), style: context.text.bodySmall),
        ],
        ...footer,
      ],
    );
  }
}

/// About the app: logo + editable text + legal links + version.
class AboutAppScreen extends ConsumerWidget {
  const AboutAppScreen({super.key, required this.version});
  final String version;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final page = ref.watch(pageProvider('about_app'));
    return Scaffold(
      appBar: AppBar(title: Text(page.value?.title(_lang(context)) ?? l.aboutTitle)),
      body: ContentPageBody(
        slug: 'about_app',
        page: page.value,
        header: Column(children: [
          const SizedBox(height: Space.x4),
          const BrandMark(size: 80),
          const SizedBox(height: Space.x2),
          Text(l.tagline, style: context.text.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: Space.x6),
        ]),
        footer: [
          const SizedBox(height: Space.x4),
          InfoBanner(text: l.aboutNotPharmacy, tone: Tone.warning, icon: AppIcons.shieldCheck),
          const SizedBox(height: Space.section),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              InfoRowTile(icon: AppIcons.users, label: l.infoAboutUs, onTap: () => context.push('/page/about_us')),
              InfoRowTile(icon: AppIcons.file, label: l.legalTerms, onTap: () => context.push('/legal/terms')),
              InfoRowTile(icon: AppIcons.lock, label: l.infoPrivacySecurity, onTap: () => context.push('/privacy')),
              InfoRowTile(icon: AppIcons.doctor, label: l.legalMedical, onTap: () => context.push('/legal/medical')),
              InfoRowTile(icon: AppIcons.packageCheck, label: l.infoDonationPolicy, onTap: () => context.push('/legal/donation_policy')),
            ]),
          ),
          const SizedBox(height: Space.x4),
          Text(l.aboutVersion(version), style: context.text.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

// ------------------------------------------------------ privacy & security
class PrivacySecurityScreen extends ConsumerWidget {
  const PrivacySecurityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final privacy = ref.watch(pageProvider('privacy')).value;
    final security = ref.watch(pageProvider('security')).value;
    final signedIn = ref.watch(currentUidProvider) != null;
    final links = [
      const SizedBox(height: Space.section),
      AppCard(
        padding: EdgeInsets.zero,
        child: Column(children: [
          InfoRowTile(icon: AppIcons.file, label: l.legalTerms, onTap: () => context.push('/legal/terms')),
          InfoRowTile(icon: AppIcons.doctor, label: l.legalMedical, onTap: () => context.push('/legal/medical')),
          if (signedIn)
            InfoRowTile(icon: AppIcons.settings, label: l.settingsTitle, onTap: () => context.push('/settings')),
        ]),
      ),
    ];
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.infoPrivacySecurity),
          bottom: TabBar(tabs: [
            Tab(text: privacy?.title(_lang(context)) ?? l.legalPrivacy),
            Tab(text: security?.title(_lang(context)) ?? l.infoSecurity),
          ]),
        ),
        body: TabBarView(children: [
          ContentPageBody(slug: 'privacy', page: privacy, footer: links),
          ContentPageBody(slug: 'security', page: security, footer: links),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------- FAQ / guide
class HelpListScreen extends ConsumerWidget {
  const HelpListScreen({super.key, required this.kind});

  /// `faq` or `guide`.
  final String kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final lang = _lang(context);
    final isGuide = kind == 'guide';
    final items = ref.watch(helpItemsProvider(kind));
    return Scaffold(
      appBar: AppBar(title: Text(isGuide ? l.infoGuide : l.infoFaq)),
      body: AsyncView(
        value: items,
        onRetry: () => ref.invalidate(helpItemsProvider(kind)),
        data: (all) {
          final list = all.where((h) => h.published).toList();
          if (list.isEmpty) {
            return EmptyState(icon: isGuide ? AppIcons.book : AppIcons.help, title: l.infoNothingYet, body: '');
          }
          return ListView(
            padding: const EdgeInsets.all(Space.screen),
            children: [
              if (isGuide) ...[
                InfoBanner(text: l.infoGuideIntro, tone: Tone.info, icon: AppIcons.book),
                const SizedBox(height: Space.x4),
              ],
              for (final (i, h) in list.indexed) ...[
                if (isGuide)
                  AppCard(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: context.colors.primarySoft,
                        child: Text('${i + 1}', style: context.text.titleSmall?.copyWith(color: context.colors.primary)),
                      ),
                      const SizedBox(width: Space.x3),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(h.title(lang), style: context.text.titleSmall),
                          const SizedBox(height: Space.x1),
                          Text(h.body(lang), style: context.text.bodyMedium),
                        ]),
                      ),
                    ]),
                  )
                else
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: ExpansionTile(
                      shape: const Border(),
                      collapsedShape: const Border(),
                      title: Text(h.title(lang), style: context.text.titleSmall),
                      childrenPadding: const EdgeInsets.fromLTRB(Space.x4, 0, Space.x4, Space.x4),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: [Text(h.body(lang), style: context.text.bodyMedium)],
                    ),
                  ),
                const SizedBox(height: Space.gap),
              ],
              const SizedBox(height: Space.x4),
              SecondaryButton(label: l.infoStillNeedHelp, icon: AppIcons.message, onPressed: () => context.push('/contact')),
            ],
          );
        },
      ),
    );
  }
}

// ------------------------------------------------------------- contact
class ContactScreen extends ConsumerWidget {
  const ContactScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final lang = _lang(context);
    final info = ref.watch(contactInfoProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.infoContact)),
      body: AsyncView(
        value: info,
        onRetry: () => ref.invalidate(contactInfoProvider),
        data: (c) {
          String digits(String v) => v.replaceAll(RegExp(r'[^0-9+]'), '');
          final address = pickLang(lang, c.addressAr, c.addressEn);
          final hours = pickLang(lang, c.hoursAr, c.hoursEn);
          return ListView(
            padding: const EdgeInsets.all(Space.screen),
            children: [
              Text(l.infoContactIntro, style: context.text.bodyLarge),
              const SizedBox(height: Space.x4),
              if (c.isEmpty)
                InfoBanner(text: l.infoContactEmpty, tone: Tone.neutral, icon: AppIcons.info)
              else
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(children: [
                    if (c.phone.isNotEmpty)
                      InfoRowTile(
                        icon: AppIcons.phone,
                        label: l.infoCall,
                        subtitle: c.phone,
                        onTap: () => openExternal(context, Uri(scheme: 'tel', path: digits(c.phone))),
                      ),
                    if (c.whatsapp.isNotEmpty)
                      InfoRowTile(
                        icon: AppIcons.whatsapp,
                        label: l.infoWhatsapp,
                        subtitle: c.whatsapp,
                        onTap: () => openExternal(
                          context,
                          Uri.https('wa.me', '/${digits(c.whatsapp).replaceAll('+', '')}'),
                        ),
                      ),
                    if (c.email.isNotEmpty)
                      InfoRowTile(
                        icon: AppIcons.mail,
                        label: l.authEmail,
                        subtitle: c.email,
                        onTap: () => openExternal(context, Uri(scheme: 'mailto', path: c.email)),
                      ),
                    if (c.website.isNotEmpty)
                      InfoRowTile(
                        icon: AppIcons.globe,
                        label: l.infoWebsite,
                        subtitle: c.website,
                        onTap: () => openExternal(context, Uri.parse(c.website)),
                      ),
                    if (c.facebook.isNotEmpty)
                      InfoRowTile(
                        icon: AppIcons.facebook,
                        label: 'Facebook',
                        subtitle: c.facebook,
                        onTap: () => openExternal(context, Uri.parse(c.facebook)),
                      ),
                    if (address.isNotEmpty)
                      InfoRowTile(
                        icon: AppIcons.mapPin,
                        label: l.infoAddress,
                        subtitle: address,
                        onTap: () => openExternal(
                          context,
                          Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': address}),
                        ),
                      ),
                    if (hours.isNotEmpty)
                      ListTile(
                        minTileHeight: Touch.min + 8,
                        leading: Icon(AppIcons.clock, color: context.colors.primary),
                        title: Text(l.infoWorkingHours, style: context.text.bodyLarge),
                        subtitle: Text(hours, style: context.text.bodySmall),
                      ),
                  ]),
                ),
              const SizedBox(height: Space.section),
              PrimaryButton(label: l.feedbackTitle, icon: AppIcons.message, onPressed: () => context.push('/feedback')),
            ],
          );
        },
      ),
    );
  }
}

// ------------------------------------------- complaints & suggestions
final _myFeedbackProvider = StreamProvider.autoDispose<List<FeedbackItem>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(feedbackRepoProvider).mine(uid);
});

String feedbackStatusLabel(AppLocalizations l, FeedbackStatus s) => switch (s) {
      FeedbackStatus.open => l.feedbackStatusOpen,
      FeedbackStatus.inProgress => l.feedbackStatusInProgress,
      FeedbackStatus.closed => l.feedbackStatusClosed,
    };

Tone feedbackStatusTone(FeedbackStatus s) => switch (s) {
      FeedbackStatus.open => Tone.warning,
      FeedbackStatus.inProgress => Tone.info,
      FeedbackStatus.closed => Tone.success,
    };

class FeedbackScreen extends ConsumerStatefulWidget {
  const FeedbackScreen({super.key});

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  final _subject = TextEditingController();
  final _message = TextEditingController();
  FeedbackKind _kind = FeedbackKind.complaint;
  bool _busy = false;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  bool get _valid =>
      Validators.lengthBetween(_subject.text, 3, 120) && Validators.lengthBetween(_message.text, 10, 2000);

  Future<void> _submit() async {
    final l = context.l10n;
    setState(() => _busy = true);
    try {
      await ref.read(feedbackRepoProvider).submit(_kind, _subject.text, _message.text);
      _subject.clear();
      _message.clear();
      if (mounted) showToast(context, l.feedbackSent);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final signedIn = ref.watch(currentUidProvider) != null;
    if (!signedIn) {
      return Scaffold(
        appBar: AppBar(title: Text(l.feedbackTitle)),
        body: EmptyState(
          icon: AppIcons.message,
          title: l.feedbackLoginTitle,
          body: l.feedbackLoginBody,
          actionLabel: l.authLogin,
          onAction: () => context.go('/login'),
        ),
      );
    }
    final mine = ref.watch(_myFeedbackProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.feedbackTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          SegmentedButton<FeedbackKind>(
            segments: [
              ButtonSegment(value: FeedbackKind.complaint, label: Text(l.feedbackComplaint), icon: const Icon(AppIcons.flag)),
              ButtonSegment(value: FeedbackKind.suggestion, label: Text(l.feedbackSuggestion), icon: const Icon(AppIcons.lightbulb)),
            ],
            selected: {_kind},
            onSelectionChanged: (s) => setState(() => _kind = s.first),
          ),
          const SizedBox(height: Space.x4),
          AppTextField(label: l.reportReason, controller: _subject, maxLength: 120, onChanged: (_) => setState(() {})),
          const SizedBox(height: Space.x4),
          AppTextField(
            label: l.feedbackMessage,
            hint: l.feedbackMessageHint,
            controller: _message,
            maxLines: 5,
            maxLength: 2000,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: Space.x4),
          PrimaryButton(label: l.commonSubmit, loading: _busy, onPressed: _valid ? _submit : null),
          const SizedBox(height: Space.section),
          SectionHeader(title: l.feedbackMine),
          AsyncView(
            value: mine,
            loading: const SkeletonList(count: 2, padding: EdgeInsets.zero),
            data: (list) => list.isEmpty
                ? InfoBanner(text: l.feedbackNone, tone: Tone.neutral, icon: AppIcons.inbox)
                : Column(children: [
                    for (final f in list) ...[
                      FeedbackCard(item: f),
                      const SizedBox(height: Space.gap),
                    ],
                  ]),
          ),
        ],
      ),
    );
  }
}

class FeedbackCard extends StatelessWidget {
  const FeedbackCard({super.key, required this.item, this.onTap});
  final FeedbackItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    return AppCard(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          StatusBadge(
            label: item.kind == FeedbackKind.complaint ? l.feedbackComplaint : l.feedbackSuggestion,
            tone: item.kind == FeedbackKind.complaint ? Tone.error : Tone.primary,
          ),
          const SizedBox(width: Space.x2),
          StatusBadge(label: feedbackStatusLabel(l, item.status), tone: feedbackStatusTone(item.status)),
          const Spacer(),
          Text(formatDate(context, item.createdAt), style: context.text.bodySmall),
        ]),
        const SizedBox(height: Space.x2),
        Text(item.subject, style: context.text.titleSmall),
        Text(item.message, style: context.text.bodyMedium),
        if (item.adminReply.isNotEmpty) ...[
          const SizedBox(height: Space.x3),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(Space.x3),
            decoration: BoxDecoration(color: c.primarySoft, borderRadius: Radii.inputR),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.feedbackAdminReply, style: context.text.labelLarge?.copyWith(color: c.primary)),
              Text(item.adminReply, style: context.text.bodyMedium),
            ]),
          ),
        ],
      ]),
    );
  }
}
