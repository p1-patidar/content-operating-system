import 'package:flutter/material.dart';
import '../core/constants/app_theme.dart';
import 'section_header.dart'; // Ensure this matches project structure

class ConsistentSection extends StatelessWidget {
  final Widget child;
  final String? title;
  final Color? accentColor;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;

  const ConsistentSection({
    super.key,
    required this.child,
    this.title,
    this.accentColor,
    this.trailing,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: EditorSpacing.sectionGap), // 24.0
      decoration: BoxDecoration(
        color: EditorColors.surfacePrimary, // 0xFF1E2129
        borderRadius: BorderRadius.circular(AppTheme.radiusMd), // 16 (assumed from context, check AppTheme)
        border: Border.all(color: Colors.white.withOpacity(0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2), 
            blurRadius: 12, 
            offset: const Offset(0, 4)
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: SectionHeader(
                title: title!,
                accentColor: accentColor ?? EditorColors.sectionAccent,
                trailing: trailing,
              ),
            ),
          Padding(
            padding: padding ?? const EdgeInsets.all(EditorSpacing.containerPadding), // 16.0
            child: child,
          ),
        ],
      ),
    );
  }
}
