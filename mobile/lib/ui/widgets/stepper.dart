import 'package:material_ui/material_ui.dart';

import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../labels.dart';
import 'buttons.dart';

/// Progress header for multi-step forms.
class StepHeader extends StatelessWidget {
  const StepHeader({super.key, required this.steps, required this.current});
  final List<String> steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.screen, Space.x2, Space.screen, Space.x2),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          for (var i = 0; i < steps.length; i++)
            Expanded(
              child: AnimatedContainer(
                duration: Motion.of(context, Motion.base),
                height: 4,
                margin: const EdgeInsetsDirectional.only(end: Space.x1),
                decoration: BoxDecoration(
                  color: i <= current ? c.primary : c.border,
                  borderRadius: BorderRadius.circular(Radii.pill),
                ),
              ),
            ),
        ]),
        const SizedBox(height: Space.x2),
        Semantics(
          header: true,
          child: Text('${current + 1}/${steps.length} • ${steps[current]}', style: context.text.titleSmall),
        ),
      ]),
    );
  }
}

class StepFooter extends StatelessWidget {
  const StepFooter({
    super.key,
    required this.canBack,
    required this.isLast,
    required this.busy,
    required this.submitLabel,
    required this.nextEnabled,
    required this.onBack,
    required this.onNext,
  });
  final bool canBack;
  final bool isLast;
  final bool busy;
  final String submitLabel;
  final bool nextEnabled;
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(Space.screen, Space.x3, Space.screen, Space.x3),
        decoration: BoxDecoration(
          color: context.colors.surface,
          border: Border(top: BorderSide(color: context.colors.border)),
        ),
        child: Row(children: [
          if (canBack) ...[
            Expanded(child: SecondaryButton(label: l.commonBack, onPressed: busy ? null : onBack)),
            const SizedBox(width: Space.gap),
          ],
          Expanded(
            flex: 2,
            child: PrimaryButton(
              label: isLast ? submitLabel : l.commonNext,
              loading: busy,
              onPressed: nextEnabled ? onNext : null,
            ),
          ),
        ]),
      ),
    );
  }
}
