import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/models.dart';
import '../labels.dart';
import 'buttons.dart';

/// Base surface card: soft border and shadow, rounded corners, optional tap
/// and optional gradient fill.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = Space.cardPadding,
    this.color,
    this.gradient,
    this.elevated = true,
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Gradient? gradient;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final b = Theme.of(context).brightness;
    final content = InkWell(onTap: onTap, child: Padding(padding: padding, child: child));
    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: Radii.cardR,
        boxShadow: elevated ? (gradient != null ? Shadows.raised(b) : Shadows.card(b)) : null,
      ),
      child: Material(
        color: gradient != null ? Colors.transparent : (color ?? c.surface),
        shape: RoundedRectangleBorder(
          borderRadius: Radii.cardR,
          side: gradient != null ? BorderSide.none : BorderSide(color: c.border.withValues(alpha: 0.7)),
        ),
        clipBehavior: Clip.antiAlias,
        child: gradient == null ? content : Ink(decoration: BoxDecoration(gradient: gradient), child: content),
      ),
    );
    return onTap == null ? card : PressScale(child: card);
  }
}

/// Gradient hero card with a large icon, title and body (screen headers,
/// status pages).
class HeroBanner extends StatelessWidget {
  const HeroBanner({super.key, required this.icon, required this.title, this.body, this.trailing});
  final IconData icon;
  final String title;
  final String? body;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      gradient: c.brandGradient,
      padding: EdgeInsets.zero,
      child: Stack(children: [
        // Soft decorative circles.
        PositionedDirectional(
          top: -40,
          end: -30,
          child: _Bubble(size: 140, color: c.onPrimary.withValues(alpha: 0.08)),
        ),
        PositionedDirectional(
          bottom: -50,
          start: -20,
          child: _Bubble(size: 110, color: c.accent.withValues(alpha: 0.18)),
        ),
        Padding(
          padding: const EdgeInsets.all(Space.x5),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: c.onPrimary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(Radii.button + 2),
                border: Border.all(color: c.onPrimary.withValues(alpha: 0.22)),
              ),
              child: Icon(icon, color: c.onPrimary, size: IconSizes.xl),
            ),
            const SizedBox(width: Space.x4),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: context.text.titleLarge?.copyWith(color: c.onPrimary, fontWeight: FontWeight.w700)),
                if (body != null) ...[
                  const SizedBox(height: Space.x1),
                  Text(body!, style: context.text.bodyMedium?.copyWith(color: c.onPrimary.withValues(alpha: 0.88))),
                ],
              ]),
            ),
            if (trailing != null) ...[const SizedBox(width: Space.x2), trailing!],
          ]),
        ),
      ]),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
      );
}

/// Small rounded status pill.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, required this.tone, this.icon});
  final String label;
  final Tone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = toneColors(context, tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.x2 + 2, vertical: Space.x1),
      decoration: BoxDecoration(color: t.bg, borderRadius: Radii.smallR),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: IconSizes.s - 2, color: t.fg), const SizedBox(width: Space.x1)],
          Text(label, style: context.text.labelSmall?.copyWith(color: t.fg, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Rounded icon tile used in cards and list rows.
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, this.tone = Tone.primary, this.size = 44});
  final IconData icon;
  final Tone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = toneColors(context, tone);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: t.bg, borderRadius: BorderRadius.circular(Radii.button)),
      child: Icon(icon, color: t.fg, size: size * 0.5),
    );
  }
}

/// Approved catalog medicine.
class MedicineCard extends StatelessWidget {
  const MedicineCard({super.key, required this.item, this.onTap});
  final CatalogItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final subtitle = [
      if (item.strength.isNotEmpty) item.strength,
      dosageFormLabel(l, item.dosageForm),
    ].join(' • ');
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          const IconTile(icon: AppIcons.pill),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.medicineName, style: context.text.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(subtitle, style: context.text.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: Space.x1),
                Row(children: [
                  Icon(AppIcons.mapPin, size: IconSizes.s, color: c.textSecondary),
                  const SizedBox(width: Space.x1),
                  Flexible(
                    child: Text('${item.facilityName} • ${item.governorate}',
                        style: context.text.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ]),
              ],
            ),
          ),
          const SizedBox(width: Space.x2),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusBadge(label: l.statusAvailable, tone: Tone.success, icon: AppIcons.shieldCheck),
              const SizedBox(height: Space.x2),
              Text(item.expiryLabel, style: context.text.labelSmall?.copyWith(color: c.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}

class DonationCard extends StatelessWidget {
  const DonationCard({super.key, required this.donation, this.onTap});
  final Donation donation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          const IconTile(icon: AppIcons.packageCheck, tone: Tone.success),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(donation.medicineName, style: context.text.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('${l.expiry}: ${donation.expiryLabel} • ${donation.quantity}×',
                    style: context.text.bodySmall),
                Text(formatDate(context, donation.updatedAt ?? donation.createdAt), style: context.text.bodySmall),
              ],
            ),
          ),
          StatusBadge(label: donationStatusLabel(l, donation.status), tone: donationStatusTone(donation.status)),
        ],
      ),
    );
  }
}

class RequestCard extends StatelessWidget {
  const RequestCard({super.key, required this.request, this.onTap, this.trailingNote});
  final MedRequest request;
  final VoidCallback? onTap;
  final String? trailingNote;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          const IconTile(icon: AppIcons.file, tone: Tone.info),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(request.medicineName, style: context.text.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  [if (request.strength.isNotEmpty) request.strength, dosageFormLabel(l, request.dosageForm), request.governorate]
                      .join(' • '),
                  style: context.text.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(trailingNote ?? formatDate(context, request.updatedAt ?? request.createdAt),
                    style: context.text.bodySmall),
              ],
            ),
          ),
          StatusBadge(label: requestStatusLabel(l, request.status), tone: requestStatusTone(request.status)),
        ],
      ),
    );
  }
}

class FacilityCard extends StatelessWidget {
  const FacilityCard({super.key, required this.facility, this.selected = false, this.onTap});
  final Facility facility;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      selected: selected,
      button: onTap != null,
      child: AppCard(
        onTap: onTap,
        color: selected ? c.primarySoft : null,
        child: Row(
          children: [
            const IconTile(icon: AppIcons.building),
            const SizedBox(width: Space.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Flexible(child: Text(facility.name, style: context.text.titleMedium, overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: Space.x1),
                    Icon(AppIcons.verified, size: IconSizes.s, color: c.primary),
                  ]),
                  Text('${facility.address} • ${facility.governorate}',
                      style: context.text.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            if (selected) Icon(AppIcons.success, color: c.primary),
          ],
        ),
      ),
    );
  }
}

/// Large quick-action tile (home screen).
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.emphasized = false,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = emphasized ? c.onPrimary : c.textPrimary;
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: AppCard(
        onTap: onTap,
        color: c.surface,
        gradient: emphasized ? c.brandGradient : null,
        padding: const EdgeInsets.all(Space.x4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: emphasized ? c.onPrimary.withValues(alpha: 0.16) : c.primarySoft,
                borderRadius: BorderRadius.circular(Radii.button),
              ),
              child: Icon(icon, color: emphasized ? c.onPrimary : c.primary),
            ),
            const SizedBox(height: Space.x3),
            Text(title, style: context.text.titleMedium?.copyWith(color: fg)),
            Text(subtitle,
                style: context.text.bodySmall?.copyWith(color: emphasized ? fg.withValues(alpha: 0.85) : null),
                maxLines: 2),
          ],
        ),
      ),
    );
  }
}

/// Compact statistic tile.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.icon, this.tone = Tone.primary});
  final String label;
  final String value;
  final IconData? icon;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          if (icon != null) ...[IconTile(icon: icon!, tone: tone, size: 40), const SizedBox(width: Space.x3)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: context.text.headlineSmall
                        ?.copyWith(color: toneColors(context, tone).fg, fontWeight: FontWeight.w700)),
                Text(label, style: context.text.bodySmall, maxLines: 2),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Section title with optional trailing action.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x3),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [context.colors.accent, context.colors.primary],
              ),
              borderRadius: BorderRadius.circular(Radii.pill),
            ),
          ),
          const SizedBox(width: Space.x2),
          Expanded(child: Semantics(header: true, child: Text(title, style: context.text.titleLarge))),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    );
  }
}

/// Label / value row for detail screens.
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.label, required this.value, this.icon});
  final String label;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.x2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: IconSizes.m, color: context.colors.textSecondary),
            const SizedBox(width: Space.x3),
          ],
          Expanded(flex: 2, child: Text(label, style: context.text.bodyMedium?.copyWith(color: context.colors.textSecondary))),
          const SizedBox(width: Space.x2),
          Expanded(flex: 3, child: Text(value, style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}

/// Coloured informational banner.
class InfoBanner extends StatelessWidget {
  const InfoBanner({super.key, required this.text, this.tone = Tone.info, this.icon, this.title});
  final String text;
  final String? title;
  final Tone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = toneColors(context, tone);
    return Container(
      padding: const EdgeInsets.all(Space.x3 + 2),
      decoration: BoxDecoration(color: t.bg, borderRadius: Radii.cardR),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? AppIcons.info, color: t.fg, size: IconSizes.m),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) Text(title!, style: context.text.titleSmall?.copyWith(color: t.fg)),
                Text(text, style: context.text.bodyMedium?.copyWith(color: t.fg)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
