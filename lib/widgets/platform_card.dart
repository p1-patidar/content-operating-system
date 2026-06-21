import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:ui'; // For ImageFilter
import 'package:flutter_svg/flutter_svg.dart';
import '../core/constants/app_theme.dart';
import '../core/constants/status_colors.dart';
import '../models.dart';

class PlatformCard extends StatelessWidget {
  final Platform platform;
  final VoidCallback onTap;

  const PlatformCard({
    super.key,
    required this.platform,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Calculate total stuck items (e.g. Editing Pending) for highlighting
    final stuckCount = platform.statusCounts[ContentStatus.editing] ?? 0;
    final hasBacklog = stuckCount > 3; // Arbitrary threshold for "Red"
    
    // Calculate total content count
    final totalCount = platform.statusCounts.values.fold<int>(0, (sum, count) => sum + count);

    // Determine active status color
    Color activeBorderColor = Colors.white.withOpacity(0.1);
    
    // Priority: Scheduled > Editing > Scripted
    if ((platform.statusCounts[ContentStatus.scheduled] ?? 0) > 0) {
       activeBorderColor = StatusColors.getTextColor(ContentStatus.scheduled).withOpacity(0.5);
    } else if ((platform.statusCounts[ContentStatus.editing] ?? 0) > 0) {
       activeBorderColor = StatusColors.getTextColor(ContentStatus.editing).withOpacity(0.5);
    } else if ((platform.statusCounts[ContentStatus.scripted] ?? 0) > 0) {
       activeBorderColor = StatusColors.getTextColor(ContentStatus.scripted).withOpacity(0.5);
    } else if (hasBacklog) {
       activeBorderColor = Colors.redAccent.withOpacity(0.3);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AppTheme.glassDecoration.copyWith(
        border: Border.all(color: activeBorderColor, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          hoverColor: Colors.white.withOpacity(0.1),
          splashColor: Colors.white.withOpacity(0.2),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      platform.displayName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontFamily: GoogleFonts.outfit().fontFamily,
                          ),
                    ),
                    Hero(
                      tag: 'platform_icon_${platform.type.name}',
                      child: _buildPlatformIcon(platform.type),
                    ),
                  ],
                ),
                const Spacer(),
                ...ContentStatus.values.where((s) => platform.statusCounts.containsKey(s) && platform.statusCounts[s]! > 0).take(4).map((status) {
                  final count = platform.statusCounts[status]!;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _statusLabel(status),
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _statusColor(status),
                          ),
                        ),
                        Text(
                          count.toString(),
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                // Micro-hints for guidance
                if (totalCount == 0) 
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "No content yet. Add idea",
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withOpacity(0.4),
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(LucideIcons.plus, size: 12, color: Colors.white.withOpacity(0.4)),
                      ],
                    ),
                  )
                else if (hasBacklog) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                         const Text(
                          "Editing backlog",
                          style: TextStyle(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 4),
                        const Icon(LucideIcons.arrowRight, size: 10, color: Colors.redAccent),
                      ],
                    ),
                  )
                ]
              ],
            ),
          ),
        ),
      ),
    );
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
      width: 24,
      height: 24,
    );
  }

  String _statusLabel(ContentStatus status) {
    switch (status) {
      case ContentStatus.idea: return 'Idea';
      case ContentStatus.scripted: return 'Scripted';
      case ContentStatus.shot: return 'Shot';
      case ContentStatus.editing: return 'Editing';
      case ContentStatus.edited: return 'Edited';
      case ContentStatus.scheduled: return 'Scheduled';
      case ContentStatus.live: return 'Live';
      case ContentStatus.published: return 'Published'; // NEW
      case ContentStatus.completed: return 'Completed';
      case ContentStatus.onHold: return 'On Hold';
    }
  }

  Color _statusColor(ContentStatus status) {
    switch (status) {
      case ContentStatus.idea: return const Color(0xFF64B5F6); // Blue
      case ContentStatus.scripted: return const Color(0xFFFFD54F); // Amber
      case ContentStatus.shot: return const Color(0xFFA1887F); // Brown
      case ContentStatus.editing: return const Color(0xFFE57373); // Red
      case ContentStatus.edited: return const Color(0xFF9575CD); // Purple
      case ContentStatus.scheduled: return const Color(0xFF4DB6AC); // Teal
      case ContentStatus.live: return const Color(0xFF81C784); // Green
      case ContentStatus.published: return const Color(0xFF81C784); // Green
      case ContentStatus.completed: return Colors.grey; 
      case ContentStatus.onHold: return Colors.grey;
    }
  }
}
