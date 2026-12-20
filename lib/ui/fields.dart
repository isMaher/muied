import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../l10n/l10n.dart';
import 'tokens.dart';

/// Label above a field. Shared by every Labeled* widget.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, {super.key, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Text(
              label,
              style: MuiedType.label.copyWith(color: context.colors.ink),
            ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      );
}

/// Text field with the label above and a soft filled input. No floating
/// label. Wrap groups of these in a Form to use [validator].
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    this.controller,
    this.initialValue,
    this.hint,
    this.helper,
    this.errorText,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.sentences,
    this.inputFormatters,
    this.autofillHints,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.autofocus = false,
    this.focusNode,
    this.prefixIcon,
    this.suffix,
    this.fieldKey,
  });

  final String label;
  final TextEditingController? controller;
  final String? initialValue;
  final String? hint;
  final String? helper;
  final String? errorText;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final bool enabled;
  final bool readOnly;
  final bool obscureText;
  final bool autofocus;
  final FocusNode? focusNode;
  final IconData? prefixIcon;

  /// Trailing widget inside the input (a unit, a clear button).
  final Widget? suffix;

  /// Key for the inner TextFormField, so tests can find it.
  final Key? fieldKey;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FieldLabel(
      label,
      child: Semantics(
        label: label,
        child: TextFormField(
          key: fieldKey,
          controller: controller,
          initialValue: initialValue,
          validator: validator,
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          textCapitalization: textCapitalization,
          inputFormatters: inputFormatters,
          autofillHints: autofillHints,
          maxLines: obscureText ? 1 : maxLines,
          minLines: minLines,
          maxLength: maxLength,
          enabled: enabled,
          readOnly: readOnly,
          obscureText: obscureText,
          autofocus: autofocus,
          focusNode: focusNode,
          style: MuiedType.body.copyWith(color: enabled ? c.ink : c.inkMuted),
          decoration: InputDecoration(
            hintText: hint,
            helperText: helper,
            errorText: errorText,
            prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, size: 20),
            suffixIcon: suffix,
          ),
        ),
      ),
    );
  }
}

/// A field-shaped button that shows a picked value. Base of the date and
/// time fields; use it directly for custom pickers.
class LabeledTapField extends StatelessWidget {
  const LabeledTapField({
    super.key,
    required this.label,
    required this.valueText,
    required this.onTap,
    this.hint,
    this.icon,
    this.errorText,
    this.helper,
    this.enabled = true,
  });

  final String label;

  /// Null or empty shows [hint].
  final String? valueText;
  final VoidCallback? onTap;
  final String? hint;
  final IconData? icon;
  final String? errorText;
  final String? helper;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final empty = valueText == null || valueText!.isEmpty;
    return FieldLabel(
      label,
      child: Semantics(
        button: true,
        label: label,
        value: empty ? hint : valueText,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(Radii.control),
            child: ExcludeSemantics(
              child: InputDecorator(
                isEmpty: empty,
                decoration: InputDecoration(
                  hintText: empty ? hint : null,
                  errorText: errorText,
                  helperText: helper,
                  enabled: enabled,
                  suffixIcon: icon == null ? null : Icon(icon, size: 18),
                  suffixIconConstraints:
                      const BoxConstraints(minWidth: 38, minHeight: 38),
                ),
                child: empty
                    ? null
                    : Text(
                        valueText!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MuiedType.body.tabular.copyWith(
                          color: enabled ? c.ink : c.inkMuted,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Date field. Opens the Material date picker.
class LabeledDateField extends StatelessWidget {
  const LabeledDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.firstDate,
    this.lastDate,
    this.hint,
    this.errorText,
    this.format,
    this.enabled = true,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;

  /// Defaults to 1900-01-01.
  final DateTime? firstDate;

  /// Defaults to ten years from now.
  final DateTime? lastDate;
  final String? hint;
  final String? errorText;

  /// Defaults to `DateFormat.yMMMd` in the current locale.
  final DateFormat? format;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final f = format ?? DateFormat.yMMMd(locale);
    return LabeledTapField(
      label: label,
      valueText: value == null ? null : f.format(value!),
      hint: hint ?? context.l10n.uiSelectDate,
      icon: Icons.calendar_today_outlined,
      errorText: errorText,
      enabled: enabled,
      onTap: () async {
        final now = DateTime.now();
        final first = firstDate ?? DateTime(1900);
        final last = lastDate ?? DateTime(now.year + 10, 12, 31);
        var initial = value ?? now;
        if (initial.isBefore(first)) initial = first;
        if (initial.isAfter(last)) initial = last;
        final picked = await showDatePicker(
          context: context,
          initialDate: initial,
          firstDate: first,
          lastDate: last,
        );
        if (picked != null) onChanged(picked);
      },
    );
  }
}

/// Time field. Opens the Material time picker.
class LabeledTimeField extends StatelessWidget {
  const LabeledTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint,
    this.errorText,
    this.enabled = true,
  });

  final String label;
  final TimeOfDay? value;
  final ValueChanged<TimeOfDay> onChanged;
  final String? hint;
  final String? errorText;
  final bool enabled;

  @override
  Widget build(BuildContext context) => LabeledTapField(
        label: label,
        valueText: value?.format(context),
        hint: hint ?? context.l10n.uiSelectTime,
        icon: Icons.schedule,
        errorText: errorText,
        enabled: enabled,
        onTap: () async {
          final picked = await showTimePicker(
            context: context,
            initialTime: value ?? TimeOfDay.now(),
          );
          if (picked != null) onChanged(picked);
        },
      );
}

/// Dropdown with the same look as the other fields. Fully controlled:
/// rebuild with the new [value] from [onChanged].
class LabeledDropdownField<T> extends StatelessWidget {
  const LabeledDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint,
    this.errorText,
  });

  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;

  /// Null disables the field.
  final ValueChanged<T?>? onChanged;
  final String? hint;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FieldLabel(
      label,
      child: Semantics(
        label: label,
        child: InputDecorator(
          isEmpty: value == null,
          decoration: InputDecoration(
            errorText: errorText,
            contentPadding: const EdgeInsetsDirectional.fromSTEB(14, 0, 8, 0),
            constraints: const BoxConstraints(minHeight: 48),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              items: items,
              onChanged: onChanged,
              isExpanded: true,
              borderRadius: BorderRadius.circular(Radii.control),
              dropdownColor: c.surface,
              elevation: 0,
              icon: Icon(Icons.expand_more, color: c.inkMuted, size: 22),
              style: MuiedType.body.copyWith(color: c.ink),
              hint: Text(
                hint ?? context.l10n.uiSelect,
                style: MuiedType.body.copyWith(color: c.inkMuted),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
