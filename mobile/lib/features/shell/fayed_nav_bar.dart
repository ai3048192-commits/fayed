import 'package:material_ui/material_ui.dart';

import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';

class FayedNavItem {
  const FayedNavItem({required this.icon, required this.label, this.badge = 0});
  final IconData icon;
  final String label;
  final int badge;
}

/// Floating, rounded bottom bar. The selected tab gets a filled gradient pill
/// with a soft glow; the others stay quiet in the secondary text color.
class FayedNavBar extends StatelessWidget {
  const FayedNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<FayedNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final b = Theme.of(context).brightness;
    return ColoredBox(
      color: c.background,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(Space.x4, Space.x1, Space.x4, Space.x3),
        child: Container(
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: Space.x1),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(Radii.sheet),
            border: Border.all(color: c.border),
            boxShadow: Shadows.raised(b),
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _NavButton(
                    item: items[i],
                    selected: i == selectedIndex,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.item, required this.selected, required this.onTap});

  final FayedNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final d = Motion.of(context, Motion.base);
    final fg = selected ? c.primary : c.textSecondary;

    Widget icon = Icon(item.icon, size: 22, color: selected ? c.onPrimary : c.textSecondary);
    if (item.badge > 0) {
      icon = Badge(
        backgroundColor: c.error,
        textColor: const Color(0xFFFFFFFF),
        label: Text(item.badge > 99 ? '99+' : '${item.badge}'),
        child: icon,
      );
    }

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: Tooltip(
        message: item.label,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(Radii.button),
            splashColor: c.primarySoft,
            highlightColor: Colors.transparent,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: d,
                  curve: Motion.standard,
                  width: selected ? 54 : 40,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Radii.pill),
                    gradient: selected
                        ? LinearGradient(
                            begin: AlignmentDirectional.topStart,
                            end: AlignmentDirectional.bottomEnd,
                            colors: [c.primaryLight, c.primary],
                          )
                        : null,
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: c.primary.withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : const [],
                  ),
                  child: AnimatedScale(
                    duration: d,
                    curve: Motion.standard,
                    scale: selected ? 1.08 : 1,
                    child: icon,
                  ),
                ),
                const SizedBox(height: Space.x1),
                AnimatedDefaultTextStyle(
                  duration: d,
                  curve: Motion.standard,
                  style: context.text.labelSmall!.copyWith(
                    color: fg,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
