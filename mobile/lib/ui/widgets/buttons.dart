import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';

/// Scales its child slightly while pressed ("scale on press").
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: widget.enabled ? (_) => setState(() => _down = true) : null,
      onPointerUp: (_) => setState(() => _down = false),
      onPointerCancel: (_) => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: Motion.of(context, Motion.fast),
        curve: Motion.standard,
        child: widget.child,
      ),
    );
  }
}

/// Primary call-to-action with built-in loading state.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.tone,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

  /// Optional override (e.g. error color for destructive actions).
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final style = tone == null
        ? null
        : FilledButton.styleFrom(backgroundColor: tone, foregroundColor: context.colors.surface);
    return PressScale(
      enabled: enabled,
      child: FilledButton(
        style: style,
        onPressed: enabled
            ? () {
                HapticFeedback.selectionClick();
                onPressed!();
              }
            : null,
        child: AnimatedSwitcher(
          duration: Motion.of(context, Motion.fast),
          child: loading
              ? SizedBox(
                  key: const ValueKey('l'),
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: context.colors.onPrimary),
                )
              : Row(
                  key: const ValueKey('c'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[Icon(icon, size: IconSizes.m), const SizedBox(width: Space.x2)],
                    Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
                  ],
                ),
        ),
      ),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({super.key, required this.label, required this.onPressed, this.icon, this.color});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      enabled: onPressed != null,
      child: OutlinedButton(
        style: color == null
            ? null
            : OutlinedButton.styleFrom(foregroundColor: color, side: BorderSide(color: color!.withValues(alpha: 0.4))),
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: IconSizes.m), const SizedBox(width: Space.x2)],
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}
