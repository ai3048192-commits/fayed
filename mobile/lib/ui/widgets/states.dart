import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../state/providers.dart';
import '../labels.dart';
import 'buttons.dart';

/// Friendly empty state with an optional action.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });
  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.x8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle),
              child: Icon(icon, size: 40, color: c.primary),
            ),
            const SizedBox(height: Space.x5),
            Text(title, style: context.text.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: Space.x2),
            Text(body, style: context.text.bodyMedium?.copyWith(color: c.textSecondary), textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: Space.x5),
              SizedBox(width: 240, child: PrimaryButton(label: actionLabel!, onPressed: onAction)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Error state with retry. Shows only a localized, generic message.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, this.onRetry});
  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.x8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(color: c.errorSoft, shape: BoxShape.circle),
              child: Icon(AppIcons.alert, size: 40, color: c.error),
            ),
            const SizedBox(height: Space.x5),
            Text(failureMessage(l, error), style: context.text.titleMedium, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: Space.x5),
              SizedBox(width: 200, child: SecondaryButton(label: l.commonRetry, onPressed: onRetry)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Pulsing placeholder block (skeleton loading). Static when reduce-motion is on.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.height = 16, this.width, this.radius = Radii.small});
  final double height;
  final double? width;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) == true) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = context.colors.surfaceMuted;
    final hi = context.colors.border;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(
            color: Color.lerp(base, hi, _c.value),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        ),
      ),
    );
  }
}

/// A list of card-shaped skeletons.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 4, this.padding = Space.screenPadding});
  final int count;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.commonLoading,
      child: ListView.separated(
        padding: padding.copyWith(top: Space.x4, bottom: Space.x4),
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: count,
        separatorBuilder: (_, _) => const SizedBox(height: Space.gap),
        itemBuilder: (_, _) => Container(
          padding: Space.cardPadding,
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: Radii.cardR,
            border: Border.all(color: context.colors.border),
          ),
          child: const Row(
            children: [
              Skeleton(height: 44, width: 44, radius: Radii.button),
              SizedBox(width: Space.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [Skeleton(width: 160), SizedBox(height: Space.x2), Skeleton(width: 100, height: 12)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Renders loading / error / data for an [AsyncValue].
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.data, this.onRetry, this.loading});
  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;
  final Widget? loading;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: Motion.of(context, Motion.base),
      child: value.when(
        skipLoadingOnReload: true,
        data: (d) => KeyedSubtree(key: const ValueKey('data'), child: data(d)),
        loading: () => KeyedSubtree(key: const ValueKey('loading'), child: loading ?? const SkeletonList()),
        error: (e, _) => KeyedSubtree(key: const ValueKey('error'), child: ErrorState(error: e, onRetry: onRetry)),
      ),
    );
  }
}

/// Slim banner shown while the device is offline.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(onlineProvider).value ?? true;
    final c = context.colors;
    return AnimatedSize(
      duration: Motion.of(context, Motion.base),
      curve: Motion.standard,
      child: online
          ? const SizedBox(width: double.infinity)
          : Semantics(
              liveRegion: true,
              child: Container(
                width: double.infinity,
                color: c.warningSoft,
                padding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x2),
                child: Row(
                  children: [
                    Icon(AppIcons.offline, size: IconSizes.s, color: c.warning),
                    const SizedBox(width: Space.x2),
                    Expanded(
                      child: Text(context.l10n.offlineTitle,
                          style: context.text.labelMedium?.copyWith(color: c.warning)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
