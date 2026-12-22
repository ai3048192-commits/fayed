import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';

class _Rule {
  const _Rule(this.ok, this.icon, this.title, this.body, {this.example});
  final bool ok;
  final IconData icon;
  final String title;
  final String body;

  /// Small text drawn inside the picture (e.g. an expiry date).
  final String? example;
}

/// "How do I know a medicine can be donated?" — an illustrated checklist
/// shown before donating, so fewer donations are refused at the pharmacy.
class DonationGuideScreen extends StatelessWidget {
  const DonationGuideScreen({super.key, this.showDonateButton = true});
  final bool showDonateButton;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final now = DateTime.now();
    final good = DateTime(now.year, now.month + 8);
    final bad = DateTime(now.year, now.month + 1);
    final accept = [
      _Rule(true, AppIcons.packageCheck, l.guideSealedTitle, l.guideSealedBody),
      _Rule(true, AppIcons.calendar, l.guideExpiryTitle, l.guideExpiryBody,
          example: '${good.month.toString().padLeft(2, '0')}/${good.year}'),
      _Rule(true, AppIcons.file, l.guideLeafletTitle, l.guideLeafletBody),
      _Rule(true, AppIcons.light, l.guideStorageTitle, l.guideStorageBody),
    ];
    final refuse = [
      _Rule(false, AppIcons.thermometer, l.guideFridgeTitle, l.guideFridgeBody),
      _Rule(false, AppIcons.calendar, l.guideShortExpiryTitle, l.guideShortExpiryBody,
          example: '${bad.month.toString().padLeft(2, '0')}/${bad.year}'),
      _Rule(false, AppIcons.packageX, l.guideOpenedTitle, l.guideOpenedBody),
      _Rule(false, AppIcons.scissors, l.guideCutTitle, l.guideCutBody),
      _Rule(false, AppIcons.ban, l.guideControlledTitle, l.guideControlledBody),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l.donationGuideTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          Text(l.guideIntro, style: context.text.bodyLarge),
          const SizedBox(height: Space.section),
          SectionHeader(title: l.guideAcceptTitle),
          for (final r in accept) ...[_RuleCard(rule: r), const SizedBox(height: Space.gap)],
          const SizedBox(height: Space.x4),
          SectionHeader(title: l.guideRefuseTitle),
          for (final r in refuse) ...[_RuleCard(rule: r), const SizedBox(height: Space.gap)],
          const SizedBox(height: Space.x4),
          InfoBanner(text: l.guideFinalNote, tone: Tone.info, icon: AppIcons.shieldCheck),
          if (showDonateButton) ...[
            const SizedBox(height: Space.section),
            PrimaryButton(label: l.guideReadyToDonate, icon: AppIcons.heartHandshake, onPressed: () => context.push('/donate')),
          ],
        ],
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({required this.rule});
  final _Rule rule;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = rule.ok ? c.success : c.error;
    final bg = rule.ok ? c.successSoft : c.errorSoft;
    return AppCard(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Picture: the item, with a big ✓ / ✗ stamp.
        SizedBox(
          width: 88,
          height: 88,
          child: Stack(clipBehavior: Clip.none, children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(color: bg, borderRadius: Radii.cardR),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(rule.icon, size: 38, color: fg),
                if (rule.example != null)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.x1),
                    child: Text(rule.example!,
                        textDirection: TextDirection.ltr,
                        style: context.text.labelSmall?.copyWith(color: fg, fontWeight: FontWeight.w700)),
                  ),
              ]),
            ),
            PositionedDirectional(
              end: 0,
              bottom: 0,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(color: fg, shape: BoxShape.circle, border: Border.all(color: c.surface, width: 3)),
                child: Icon(rule.ok ? AppIcons.success : AppIcons.close, size: 16, color: c.onPrimary),
              ),
            ),
          ]),
        ),
        const SizedBox(width: Space.x4),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(rule.title, style: context.text.titleMedium?.copyWith(color: fg)),
            const SizedBox(height: Space.x1),
            Text(rule.body, style: context.text.bodyMedium),
          ]),
        ),
      ]),
    );
  }
}
