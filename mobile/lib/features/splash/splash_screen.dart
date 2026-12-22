import 'package:material_ui/material_ui.dart';

import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/brand.dart';

/// Shown while the session and profile are being resolved. The router moves
/// away from it automatically.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Motion.of(context, Motion.slow),
          curve: Motion.standard,
          builder: (_, v, child) => Opacity(
            opacity: v,
            child: Transform.scale(scale: 0.92 + 0.08 * v, child: child),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandMark(size: 96),
              const SizedBox(height: Space.x3),
              Text(context.l10n.tagline,
                  style: context.text.bodyLarge?.copyWith(color: context.colors.textSecondary)),
              const SizedBox(height: Space.x8),
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 2.5, semanticsLabel: context.l10n.commonLoading),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
