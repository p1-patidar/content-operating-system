import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/constants/app_theme.dart';
import '../core/constants/status_colors.dart';
import '../models.dart';
import 'hover_feedback.dart';

class PlatformListRow extends StatelessWidget {
  final Platform platform;
  final VoidCallback onTap;

  const PlatformListRow({
    super.key,
    required this.platform,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return HoverScaleWidget(
      hoverScale: 1.01,
      pressScale: 0.99,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: EditorColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 4, offset: const Offset(0, 2)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            hoverColor: Colors.white.withOpacity(0.06),
            splashColor: Colors.white.withOpacity(0.1),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
              child: Row(
                children: [
                   // 1. Icon & Name
                   Hero(
                     tag: 'platform_icon_${platform.type.name}',
                     child: _buildPlatformIcon(platform.type),
                   ),
                   const SizedBox(width: 16),
                   Text(
                     platform.displayName,
                     style: Theme.of(context).textTheme.titleMedium?.copyWith(
                           color: EditorColors.primaryText,
                           fontFamily: GoogleFonts.outfit().fontFamily,
                           fontSize: 18,
                           fontWeight: FontWeight.w600,
                         ),
                   ),
                  
                   const Spacer(),
                   
                   // 2. High-Level Summary (Right Side)
                   ..._buildCompactStatusSummary(context),
                   
                   const SizedBox(width: 12),
                   const Icon(LucideIcons.chevronRight, color: EditorColors.secondaryText, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildCompactStatusSummary(BuildContext context) {
    List<Widget> badges = [];
    
    // Check Scheduled
    final scheduled = platform.statusCounts[ContentStatus.scheduled] ?? 0;
    if (scheduled > 0) {
      badges.add(_buildBadge(context, ContentStatus.scheduled, scheduled));
    }
    
    // Check Editing
    final editing = platform.statusCounts[ContentStatus.editing] ?? 0;
    if (editing > 0) {
      badges.add(_buildBadge(context, ContentStatus.editing, editing));
    }
    
    // Check Scripted (only if we have space, max 2 items)
    final scripted = platform.statusCounts[ContentStatus.scripted] ?? 0;
    if (badges.length < 2 && scripted > 0) {
      badges.add(_buildBadge(context, ContentStatus.scripted, scripted));
    }

    // Check Ideas (only if totally empty)
    final ideas = platform.statusCounts[ContentStatus.idea] ?? 0;
    if (badges.isEmpty && ideas > 0) {
        badges.add(_buildBadge(context, ContentStatus.idea, ideas));
    }
    
    // Add spacing between badges
    if (badges.isNotEmpty) {
       return badges.expand((element) => [element, const SizedBox(width: 8)]).toList()..removeLast();
    }
    
    return [
       Row(
         mainAxisSize: MainAxisSize.min,
         children: [
           Text("Add ideas", style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12)),
           const SizedBox(width: 4),
           Icon(LucideIcons.plus, size: 13, color: Colors.white.withOpacity(0.4)),
         ],
       ),
    ];
  }
  
  Widget _buildBadge(BuildContext context, ContentStatus status, int count) {
      final color = StatusColors.getTextColor(status);
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          border: Border.all(color: color.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(AppTheme.radiusSm - 4), // 6px for tiny badges
        ),
        child: Row(
          children: [
            Text(
              count.toString(),
              style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(width: 4),
            Text(
              _getStatusLabel(status),
              style: TextStyle(color: color.withOpacity(0.8), fontSize: 10, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
  }

  /// Returns human-readable status label
  String _getStatusLabel(ContentStatus status) {
    switch (status) {
      case ContentStatus.idea: return 'Ideas';
      case ContentStatus.scripted: return 'Scripted';
      case ContentStatus.shot: return 'Shot';
      case ContentStatus.editing: return 'Editing';
      case ContentStatus.edited: return 'Edited';
      case ContentStatus.scheduled: return 'Scheduled';
      case ContentStatus.live: return 'Live';
      case ContentStatus.published: return 'Published';
      case ContentStatus.completed: return 'Done';
      case ContentStatus.onHold: return 'Hold';
    }
  }

  Widget _buildPlatformIcon(PlatformType type) {
    String assetPath;
    switch (type) {
      case PlatformType.youtube:
        assetPath = 'assets/icons/youtube.svg';
        break;
      case PlatformType.instagram:
        assetPath = 'assets/icons/instagram.svg';
        break;
      case PlatformType.x:
        assetPath = 'assets/icons/x.svg';
        break;
      case PlatformType.linkedin:
        assetPath = 'assets/icons/linkedin.svg';
        break;
    }
    return SvgPicture.asset(
      assetPath,
      width: 24, // Smaller icon for list row
      height: 24,
    );
  }
}
