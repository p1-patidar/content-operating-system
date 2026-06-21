import 'package:flutter/material.dart';
import '../models.dart';
import '../core/constants/status_colors.dart';
import '../core/utils/relative_date_formatter.dart';

class ContentListItem extends StatelessWidget {
  final ContentItem item;
  final bool? isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final Function(bool?)? onSelectToggle;
  final VoidCallback? onDelete; // If we want to handle swipe-to-delete internal logic differently

  const ContentListItem({
    super.key,
    required this.item,
    this.isSelected,
    required this.onTap,
    required this.onLongPress,
    this.onSelectToggle,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final bool selectionMode = isSelected != null;
    final bool selected = isSelected == true;
    final nextAction = _getNextAction(item.status);

    return Container(
      decoration: BoxDecoration(
        color: selected ? Colors.blue.withOpacity(0.1) : Colors.white.withOpacity(0.02), // Subtle card background
        border: Border.all(
            color: selected ? Colors.blueAccent : Colors.white.withOpacity(0.05),
            width: selected ? 1.5 : 1
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: selected ? [
           BoxShadow(color: Colors.blueAccent.withOpacity(0.1), blurRadius: 8, spreadRadius: 1)
        ] : [],
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), // Added margin for card look
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: selectionMode ? () => onSelectToggle?.call(!selected) : onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Row(
              children: [
                if (selectionMode)
                   Padding(
                     padding: const EdgeInsets.only(right: 12),
                     child: Checkbox(
                       value: selected, 
                       onChanged: onSelectToggle,
                       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                     ),
                   )
                else
                   // Leading Status Icon instead of just text
                   Container(
                     padding: const EdgeInsets.all(10),
                     decoration: BoxDecoration(
                       color: StatusColors.getBackgroundColor(item.status).withOpacity(0.1),
                       shape: BoxShape.circle,
                     ),
                     child: Icon(
                       StatusColors.getIcon(item.status),
                       color: StatusColors.getTextColor(item.status),
                       size: 20,
                     ),
                   ),

                const SizedBox(width: 16),
                
                // MAIN CONTENT
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.bold, // Requested Bold
                          fontSize: 16,
                          color: Colors.white,
                          letterSpacing: 0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      // Next action hint
                      if (nextAction != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          nextAction,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white54,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Row(
                        children: [
                           // Platform Badge (Small)
                           Icon(
                             item.platform == PlatformType.youtube ? Icons.play_circle : 
                             item.platform == PlatformType.instagram ? Icons.camera : Icons.article,
                             size: 12,
                             color: Colors.white54,
                           ),
                           const SizedBox(width: 4),
                           Text(
                             "${item.type.name.toUpperCase()}",
                             style: const TextStyle(
                               fontSize: 10,
                               color: Colors.white54,
                               fontWeight: FontWeight.w600,
                               letterSpacing: 0.5,
                             ),
                           ),
                           const SizedBox(width: 12),
                           
                           // Date with Italic styling
                           const Icon(Icons.access_time, size: 12, color: Colors.white38),
                           const SizedBox(width: 4),
                           Text(
                             RelativeDateFormatter.formatTimeSince(item.updatedAt),
                             style: const TextStyle(
                               fontSize: 10,
                               color: Colors.white38,
                               fontStyle: FontStyle.italic,
                             ),
                           ),
                           
                           // Script length indicator
                           if (item.script != null && item.script!.isNotEmpty) ...[
                             const SizedBox(width: 12),
                             Icon(Icons.notes, size: 12, color: Colors.purpleAccent.withOpacity(0.7)),
                             const SizedBox(width: 4),
                             Text(
                               _getScriptLength(item.script!),
                               style: TextStyle(
                                 fontSize: 10,
                                 color: Colors.purpleAccent.withOpacity(0.7),
                                 fontWeight: FontWeight.w500,
                               ),
                             ),
                           ],
                        ],
                      )
                    ],
                  ),
                ),

                // Trailing: Progress + Status
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildStatusBadge(context, item.status),
                    const SizedBox(height: 6),
                    // Progress bar
                    SizedBox(
                      width: 60,
                      child: Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: LinearProgressIndicator(
                                value: _getProgressPercentage(item.status) / 100,
                                backgroundColor: Colors.white.withOpacity(0.1),
                                valueColor: AlwaysStoppedAnimation(
                                  StatusColors.getTextColor(item.status).withOpacity(0.7),
                                ),
                                minHeight: 4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${_getProgressPercentage(item.status)}%',
                            style: TextStyle(
                              fontSize: 8,
                              color: Colors.white.withOpacity(0.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Returns the next action hint based on current status
  String? _getNextAction(ContentStatus status) {
    switch (status) {
      case ContentStatus.idea: return '→ Script';
      case ContentStatus.scripted: return '→ Shoot';
      case ContentStatus.shot: return '→ Edit';
      case ContentStatus.editing: return '→ Review';
      case ContentStatus.edited: return '→ Schedule';
      case ContentStatus.scheduled: return '→ Publish';
      case ContentStatus.live: return null; // Already published
      case ContentStatus.published: return null; // Already published
      case ContentStatus.completed: return '✓ Done';
      case ContentStatus.onHold: return '⏸ Resume';
    }
  }

  /// Returns progress percentage through the workflow (0-100)
  int _getProgressPercentage(ContentStatus status) {
    switch (status) {
      case ContentStatus.idea: return 10;
      case ContentStatus.scripted: return 25;
      case ContentStatus.shot: return 40;
      case ContentStatus.editing: return 55;
      case ContentStatus.edited: return 70;
      case ContentStatus.scheduled: return 85;
      case ContentStatus.live: return 100;
      case ContentStatus.published: return 100;
      case ContentStatus.completed: return 100;
      case ContentStatus.onHold: return 0;
    }
  }

  /// Returns a human-readable script length indicator
  String _getScriptLength(String script) {
    final wordCount = script.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    if (wordCount < 50) return '~30s';      // Very short
    if (wordCount < 150) return '~1min';    // Short
    if (wordCount < 300) return '~2min';    // Medium
    if (wordCount < 500) return '~4min';    // Long
    return '5min+';                          // Very long
  }

  Widget _buildStatusBadge(BuildContext context, ContentStatus status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: StatusColors.getBackgroundColor(status), // Requested Background Color
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: StatusColors.getTextColor(status).withOpacity(0.3)),
      ),
      child: Text(
        status.name.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: StatusColors.getTextColor(status), // Requested Text Color
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
