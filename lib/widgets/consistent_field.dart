import 'package:flutter/material.dart';
import '../core/constants/app_theme.dart';

// Wrapper/Adapter for standardized input fields
// Replaces PcosTextField logic with EditorColors compliance
class ConsistentField extends StatelessWidget {
  final String label;
  final String? initialValue;
  final FormFieldValidator<String>? validator;
  final TextEditingController? controller;
  final String? hintText;
  final String? helperText;
  final int maxLines;
  final int? minLines;
  final bool readOnly;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final TextStyle? style;
  final String? errorText;

  const ConsistentField({
    super.key,
    required this.label,
    this.controller, // Made nullable
    this.initialValue,
    this.hintText,
    this.helperText,
    this.maxLines = 1,
    this.minLines,
    this.readOnly = false,
    this.onTap,
    this.onChanged,
    this.prefixIcon,
    this.suffixIcon,
    this.keyboardType,
    this.style,
    this.validator,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // 1. Label above field (Standardized Hierarchy)
        Padding(
          padding: const EdgeInsets.only(bottom: EditorSpacing.labelGap, left: 2.0),
          child: Text(
            label,
            style: EditorTypography.editorLabel,
          ),
        ),
        
        // 2. Input Container
        TextFormField(
          controller: controller,
          initialValue: initialValue,
          validator: validator,
          maxLines: maxLines,
          minLines: minLines,
          readOnly: readOnly,
          onTap: onTap,
          onChanged: onChanged,
          keyboardType: keyboardType,
          style: style ?? EditorTypography.editorInput, // Semantic Token
          cursorColor: EditorColors.interactiveAccent, // Semantic Token
          decoration: InputDecoration(
            hintText: hintText,
            helperText: helperText,
            helperStyle: EditorTypography.editorHelper, // Semantic Token
            hintStyle: const TextStyle(color: Colors.white24),
            filled: true,
            fillColor: EditorColors.inputSurface, // Semantic Token
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusSm + 2), // 12
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusSm + 2),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusSm + 2),
              borderSide: const BorderSide(color: EditorColors.interactiveAccent, width: 1),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusSm + 2),
              borderSide: const BorderSide(color: AppTheme.primaryError, width: 1),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusSm + 2),
              borderSide: const BorderSide(color: AppTheme.primaryError, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: EditorSpacing.elementGap, vertical: 14),
            isDense: true,
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
            errorText: errorText,
          ),
        ),
      ],
    );
  }
}
