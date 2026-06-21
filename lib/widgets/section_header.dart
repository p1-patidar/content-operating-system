import 'package:flutter/material.dart';
import '../core/constants/app_theme.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final Color? accentColor;
  final Widget? trailing;

  const SectionHeader({
    super.key,
    required this.title,
    this.accentColor,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          // Accent Dot / Indicator
          Container(
            width: 8, height: 8,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: accentColor ?? EditorColors.sectionAccent,
              shape: BoxShape.circle,
            ),
          ),
          // Title
          Text(
            title,
            style: EditorTypography.editorSectionHeader.copyWith(
              color: accentColor ?? EditorColors.primaryText,
            ),
          ),
          if (trailing != null) ...[
            const Spacer(),
            trailing!,
          ]
        ],
      ),
    );
  }
}
