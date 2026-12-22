import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../labels.dart';

/// Labelled text input. The label sits above the field (clearer for Arabic
/// and for older users than a floating label).
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.icon,
    this.validator,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.obscure = false,
    this.maxLength,
    this.maxLines = 1,
    this.autofillHints,
    this.inputFormatters,
    this.enabled = true,
    this.optional = false,
    this.optionalLabel,
    this.textDirection,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? helper;
  final IconData? icon;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final bool obscure;
  final int? maxLength;
  final int maxLines;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;
  final bool optional;
  final String? optionalLabel;
  final TextDirection? textDirection;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: Space.x1, bottom: Space.x2),
          child: Text.rich(
            TextSpan(children: [
              TextSpan(text: widget.label),
              if (widget.optional && widget.optionalLabel != null)
                TextSpan(text: '  (${widget.optionalLabel})', style: TextStyle(color: c.textSecondary, fontWeight: FontWeight.w400)),
            ]),
            style: context.text.titleSmall,
          ),
        ),
        TextFormField(
          controller: widget.controller,
          validator: widget.validator,
          keyboardType: widget.keyboardType,
          textInputAction: widget.maxLines > 1 ? TextInputAction.newline : widget.textInputAction,
          obscureText: _hidden,
          maxLength: widget.maxLength,
          maxLines: widget.obscure ? 1 : widget.maxLines,
          minLines: widget.maxLines > 1 ? 3 : 1,
          autofillHints: widget.autofillHints,
          inputFormatters: widget.inputFormatters,
          enabled: widget.enabled,
          textDirection: widget.textDirection,
          onChanged: widget.onChanged,
          onFieldSubmitted: widget.onSubmitted,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          style: context.text.bodyLarge,
          decoration: InputDecoration(
            hintText: widget.hint,
            helperText: widget.helper,
            helperMaxLines: 3,
            counterText: '',
            prefixIcon: widget.icon == null ? null : Icon(widget.icon, size: IconSizes.m),
            suffixIcon: widget.obscure
                ? IconButton(
                    tooltip: _hidden ? context.l10n.commonShowPassword : context.l10n.commonHidePassword,
                    icon: Icon(_hidden ? AppIcons.eye : AppIcons.eyeOff, size: IconSizes.m),
                    onPressed: () => setState(() => _hidden = !_hidden),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

/// Rounded search input.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.hint,
    this.controller,
    this.onChanged,
    this.onTap,
    this.readOnly = false,
    this.autofocus = false,
  });

  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final bool readOnly;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      textField: true,
      label: hint,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        onTap: onTap,
        readOnly: readOnly,
        autofocus: autofocus,
        textInputAction: TextInputAction.search,
        style: context.text.bodyLarge,
        decoration: InputDecoration(
          hintText: hint,
          contentPadding: const EdgeInsets.symmetric(horizontal: Space.x5, vertical: Space.x4),
          prefixIcon: Padding(
            padding: const EdgeInsetsDirectional.only(start: Space.x4, end: Space.x2),
            child: Icon(AppIcons.search, size: IconSizes.l, color: c.primary),
          ),
          suffixIcon: controller == null
              ? null
              : ListenableBuilder(
                  listenable: controller!,
                  builder: (context, _) => controller!.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                          icon: const Icon(AppIcons.close, size: IconSizes.m),
                          onPressed: () {
                            controller!.clear();
                            onChanged?.call('');
                          },
                        ),
                ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.pill), borderSide: BorderSide(color: c.border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.pill), borderSide: BorderSide(color: c.border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.pill), borderSide: BorderSide(color: c.primary, width: 1.5)),
        ),
      ),
    );
  }
}

/// Labelled dropdown.
class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.label,
    required this.items,
    required this.value,
    required this.onChanged,
    required this.itemLabel,
    this.hint,
    this.validator,
  });

  final String label;
  final List<T> items;
  final T? value;
  final ValueChanged<T?> onChanged;
  final String Function(T) itemLabel;
  final String? hint;
  final String? Function(T?)? validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: Space.x1, bottom: Space.x2),
          child: Text(label, style: context.text.titleSmall),
        ),
        DropdownButtonFormField<T>(
          initialValue: value,
          isExpanded: true,
          validator: validator,
          hint: hint == null ? null : Text(hint!),
          borderRadius: Radii.inputR,
          dropdownColor: context.colors.surface,
          items: [
            for (final i in items)
              DropdownMenuItem<T>(value: i, child: Text(itemLabel(i), overflow: TextOverflow.ellipsis)),
          ],
          onChanged: onChanged,
        ),
      ],
    );
  }
}
