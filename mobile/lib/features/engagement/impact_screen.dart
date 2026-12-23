import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/engagement_models.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_config.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/feedback.dart';
import '../../ui/widgets/fields.dart';
import '../../ui/widgets/states.dart';

final impactProvider = FutureProvider.autoDispose<Impact>((ref) {
  ref.watch(currentUidProvider);
  return ref.watch(engagementRepoProvider).impact();
});

final inviteCodeProvider = FutureProvider.autoDispose<String>((ref) {
  ref.watch(currentUidProvider);
  return ref.watch(engagementRepoProvider).inviteCode();
});

String _n(BuildContext context, int v) => NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag()).format(v);

({IconData icon, String title, String body}) badgeInfo(AppLocalizations l, ImpactBadge b) => switch (b.code) {
      'first_box' => (icon: AppIcons.packageCheck, title: l.badgeFirstBox, body: l.badgeFirstBoxBody),
      'five_boxes' => (icon: AppIcons.package, title: l.badgeFiveBoxes, body: l.badgeBoxesBody(b.goal)),
      'twenty_boxes' => (icon: AppIcons.gift, title: l.badgeTwentyBoxes, body: l.badgeBoxesBody(b.goal)),
      'fifty_boxes' => (icon: AppIcons.award, title: l.badgeFiftyBoxes, body: l.badgeBoxesBody(b.goal)),
      'first_patient' => (icon: AppIcons.heartHandshake, title: l.badgeFirstPatient, body: l.badgeFirstPatientBody),
      'ten_patients' => (icon: AppIcons.users, title: l.badgeTenPatients, body: l.badgePatientsBody(b.goal)),
      'campaigner' => (icon: AppIcons.target, title: l.badgeCampaigner, body: l.badgeCampaignerBody),
      'ambassador' => (icon: AppIcons.share, title: l.badgeAmbassador, body: l.badgeAmbassadorBody(b.goal)),
      _ => (icon: AppIcons.sparkles, title: b.code, body: ''),
    };

/// "Your impact": boxes donated, patients helped, money saved, badges.
class ImpactScreen extends ConsumerWidget {
  const ImpactScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(title: Text(l.impactTitle)),
      body: AsyncView(
        value: ref.watch(impactProvider),
        onRetry: () => ref.invalidate(impactProvider),
        data: (i) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(impactProvider),
          child: ListView(
            padding: const EdgeInsets.all(Space.screen),
            children: [
              // Hero
              Container(
                padding: const EdgeInsets.all(Space.x5),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [c.primary, c.primaryLight]),
                  borderRadius: Radii.cardR,
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(AppIcons.heartHandshake, color: c.onPrimary, size: IconSizes.xl),
                  const SizedBox(height: Space.x3),
                  Text(
                    i.patients > 0 ? l.impactHeroPatients(i.patients) : (i.boxes > 0 ? l.impactHeroBoxes(i.boxes) : l.impactHeroEmpty),
                    style: context.text.titleLarge?.copyWith(color: c.onPrimary),
                  ),
                  const SizedBox(height: Space.x1),
                  Text(l.impactHeroSub, style: context.text.bodyMedium?.copyWith(color: c.onPrimary.withValues(alpha: .9))),
                ]),
              ),
              const SizedBox(height: Space.section),
              GridView(
                // Fixed tile height: tiles no longer grow with the screen width (tablets).
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: Space.gap,
                  crossAxisSpacing: Space.gap,
                  mainAxisExtent: 112,
                ),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  StatTile(label: l.impactBoxes, value: _n(context, i.boxes), icon: AppIcons.packageCheck),
                  StatTile(label: l.impactPatients, value: _n(context, i.patients), icon: AppIcons.users, tone: Tone.success),
                  StatTile(label: l.impactValue, value: l.impactValueEgp(_n(context, i.valueEgp)), icon: AppIcons.coins, tone: Tone.warning),
                  StatTile(label: l.impactDonations, value: _n(context, i.donations), icon: AppIcons.history, tone: Tone.info),
                ],
              ),
              if (i.boxValueEgp > 0) ...[
                const SizedBox(height: Space.x2),
                Text(l.impactValueNote(_n(context, i.boxValueEgp)), style: context.text.bodySmall),
              ],
              const SizedBox(height: Space.section),
              SectionHeader(title: l.impactBadges),
              for (final b in i.badges) ...[_BadgeTile(badge: b), const SizedBox(height: Space.x2)],
              const SizedBox(height: Space.section),
              PrimaryButton(label: l.impactDonateAgain, icon: AppIcons.add, onPressed: () => context.push('/donate')),
              const SizedBox(height: Space.gap),
              SecondaryButton(label: l.inviteTitle, icon: AppIcons.share, onPressed: () => context.push('/invite')),
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge});
  final ImpactBadge badge;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final info = badgeInfo(l, badge);
    return AppCard(
      color: badge.earned ? c.accentSoft : null,
      child: Row(children: [
        Opacity(
          opacity: badge.earned ? 1 : .45,
          child: IconTile(icon: info.icon, tone: badge.earned ? Tone.warning : Tone.neutral),
        ),
        const SizedBox(width: Space.x3),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(info.title, style: context.text.titleSmall)),
              if (badge.earned) Icon(AppIcons.verified, size: IconSizes.m, color: c.warning),
            ]),
            Text(info.body, style: context.text.bodySmall),
            if (!badge.earned) ...[
              const SizedBox(height: Space.x2),
              ClipRRect(
                borderRadius: Radii.smallR,
                child: LinearProgressIndicator(value: badge.ratio, minHeight: 6, backgroundColor: c.surfaceMuted),
              ),
              const SizedBox(height: Space.x1),
              Text('${badge.progress} / ${badge.goal}', style: context.text.labelSmall),
            ],
          ]),
        ),
      ]),
    );
  }
}

/// Share the app with friends, with a personal invite code.
class InviteScreen extends ConsumerStatefulWidget {
  const InviteScreen({super.key});

  @override
  ConsumerState<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends ConsumerState<InviteScreen> {
  final _code = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  String _message(String code) {
    final l = context.l10n;
    final config = ref.read(appConfigProvider);
    final lang = Localizations.localeOf(context).languageCode;
    final custom = config.shareMessage(lang);
    final ios = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final url = config.storeUrl(ios);
    return [
      custom.isNotEmpty ? custom : l.inviteDefaultMessage(config.appName(lang)),
      if (url.isNotEmpty) url,
      l.inviteCodeLine(code),
    ].join('\n\n');
  }

  Future<void> _redeem() async {
    final code = _code.text.trim();
    if (code.length != 8) return showToast(context, context.l10n.inviteCodeInvalid, error: true);
    setState(() => _busy = true);
    try {
      await ref.read(engagementRepoProvider).redeemInvite(code);
      if (mounted) {
        _code.clear();
        showToast(context, context.l10n.inviteRedeemed);
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final user = ref.watch(currentUserProvider).value;
    final isNew = user?.createdAt != null && DateTime.now().difference(user!.createdAt!).inDays < 30;
    final invites = ref.watch(impactProvider).value?.invites ?? 0;
    return Scaffold(
      appBar: AppBar(title: Text(l.inviteTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle),
              child: Icon(AppIcons.gift, size: 44, color: c.primary),
            ),
          ),
          const SizedBox(height: Space.x4),
          Text(l.inviteHeadline, textAlign: TextAlign.center, style: context.text.headlineSmall),
          const SizedBox(height: Space.x2),
          Text(l.inviteBody, textAlign: TextAlign.center, style: context.text.bodyMedium?.copyWith(color: c.textSecondary)),
          const SizedBox(height: Space.section),
          AsyncView(
            value: ref.watch(inviteCodeProvider),
            onRetry: () => ref.invalidate(inviteCodeProvider),
            loading: const Skeleton(height: 120),
            data: (code) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              AppCard(
                child: Column(children: [
                  Text(l.inviteYourCode, style: context.text.labelLarge),
                  const SizedBox(height: Space.x2),
                  SelectableText(
                    code,
                    textDirection: TextDirection.ltr,
                    style: context.text.headlineMedium?.copyWith(letterSpacing: 4, color: c.primary),
                  ),
                  TextButton.icon(
                    icon: const Icon(AppIcons.copy, size: IconSizes.s),
                    label: Text(l.inviteCopy),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: _message(code)));
                      if (context.mounted) showToast(context, l.inviteCopied);
                    },
                  ),
                ]),
              ),
              const SizedBox(height: Space.x4),
              PrimaryButton(
                label: l.inviteShare,
                icon: AppIcons.share,
                onPressed: () => SharePlus.instance.share(ShareParams(text: _message(code), subject: l.inviteTitle)),
              ),
            ]),
          ),
          if (invites > 0) ...[
            const SizedBox(height: Space.x4),
            InfoBanner(text: l.inviteCount(invites), tone: Tone.success, icon: AppIcons.users),
          ],
          if (isNew) ...[
            const SizedBox(height: Space.section),
            SectionHeader(title: l.inviteHaveCode),
            AppTextField(
              label: l.inviteEnterCode,
              controller: _code,
              icon: AppIcons.gift,
              maxLength: 8,
              textDirection: TextDirection.ltr,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                TextInputFormatter.withFunction((_, v) => v.copyWith(text: v.text.toUpperCase())),
              ],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _redeem(),
            ),
            const SizedBox(height: Space.x2),
            SecondaryButton(label: l.inviteRedeem, onPressed: _busy ? null : _redeem),
          ],
        ],
      ),
    );
  }
}
