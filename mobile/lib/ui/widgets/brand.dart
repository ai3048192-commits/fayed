import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../labels.dart';

/// FAYED brand mark (placeholder until a final logo is supplied).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 72, this.showWordmark = true});
  final double size;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: context.l10n.appFullName,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Same artwork as the launcher icon (assets/images/app_icon.png).
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(size * 0.23),
              boxShadow: Shadows.raised(Theme.of(context).brightness),
            ),
            child: Image.asset(
              'assets/images/app_icon.png',
              width: size,
              height: size,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => Container(
                decoration: BoxDecoration(
                  gradient: c.brandGradient,
                  borderRadius: BorderRadius.circular(size * 0.23),
                ),
                child: Icon(AppIcons.heartHandshake, color: c.onPrimary, size: size * 0.5),
              ),
            ),
          ),
          if (showWordmark) ...[
            const SizedBox(height: Space.x3),
            Text(context.l10n.appName, style: context.text.displaySmall?.copyWith(color: c.primary)),
          ],
        ],
      ),
    );
  }
}
