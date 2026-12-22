import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../labels.dart';
import 'buttons.dart';
import 'fields.dart';

/// Toasts.
void showToast(BuildContext context, String message, {bool error = false}) {
  final c = context.colors;
  if (error) {
    HapticFeedback.heavyImpact();
  } else {
    HapticFeedback.lightImpact();
  }
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      backgroundColor: error ? c.error : c.textPrimary,
      content: Row(children: [
        Icon(error ? AppIcons.alert : AppIcons.success, color: c.background, size: IconSizes.m),
        const SizedBox(width: Space.x3),
        Expanded(child: Text(message, style: TextStyle(color: c.background))),
      ]),
    ));
}

void showError(BuildContext context, Object error) => showToast(context, failureMessage(context.l10n, error), error: true);

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  String? body,
  String? confirmLabel,
  bool destructive = false,
}) async {
  final l = context.l10n;
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: body == null ? null : Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.commonCancel)),
        FilledButton(
          style: destructive ? FilledButton.styleFrom(backgroundColor: ctx.colors.error, minimumSize: const Size(96, 44)) : FilledButton.styleFrom(minimumSize: const Size(96, 44)),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel ?? l.commonConfirm),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Bottom sheet that collects a required text (reason, info request, note...).
Future<String?> textInputSheet(
  BuildContext context, {
  required String title,
  required String hint,
  required String submitLabel,
  int minLength = 5,
  int maxLength = 500,
  bool destructive = false,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: AnimationStyle(duration: Motion.of(context, Motion.slow), reverseDuration: Motion.of(context, Motion.base)),
    builder: (ctx) => _TextSheet(
      title: title,
      hint: hint,
      submitLabel: submitLabel,
      minLength: minLength,
      maxLength: maxLength,
      destructive: destructive,
    ),
  );
}

class _TextSheet extends StatefulWidget {
  const _TextSheet({
    required this.title,
    required this.hint,
    required this.submitLabel,
    required this.minLength,
    required this.maxLength,
    required this.destructive,
  });
  final String title;
  final String hint;
  final String submitLabel;
  final int minLength;
  final int maxLength;
  final bool destructive;

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: Space.screen,
        right: Space.screen,
        bottom: MediaQuery.viewInsetsOf(context).bottom + Space.x5,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title, style: context.text.titleLarge),
          const SizedBox(height: Space.x4),
          AppTextField(
            label: widget.hint,
            controller: _c,
            maxLines: 4,
            maxLength: widget.maxLength,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: Space.x4),
          PrimaryButton(
            label: widget.submitLabel,
            tone: widget.destructive ? context.colors.error : null,
            onPressed: _c.text.trim().length >= widget.minLength ? () => Navigator.pop(context, _c.text.trim()) : null,
          ),
        ],
      ),
    );
  }
}

/// Animated success confirmation (scale + fade check mark).
Future<void> showSuccessSheet(BuildContext context, {required String title, required String body}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isDismissible: true,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.x6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.6, end: 1),
            duration: Motion.of(ctx, Motion.slow),
            curve: Curves.elasticOut,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(color: ctx.colors.successSoft, shape: BoxShape.circle),
              child: Icon(AppIcons.success, size: 44, color: ctx.colors.success),
            ),
          ),
          const SizedBox(height: Space.x4),
          Semantics(liveRegion: true, child: Text(title, style: ctx.text.titleLarge, textAlign: TextAlign.center)),
          const SizedBox(height: Space.x2),
          Text(body, style: ctx.text.bodyMedium?.copyWith(color: ctx.colors.textSecondary), textAlign: TextAlign.center),
          const SizedBox(height: Space.x5),
          SizedBox(width: double.infinity, child: PrimaryButton(label: ctx.l10n.commonDone, onPressed: () => Navigator.pop(ctx))),
        ],
      ),
    ),
  );
}
