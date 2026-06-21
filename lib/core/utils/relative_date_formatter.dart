/// Relative date formatting utilities for user-friendly date display.
/// Shows "Today", "Yesterday", "3 days ago", etc. instead of absolute dates.
class RelativeDateFormatter {
  static String format(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDate = DateTime(date.year, date.month, date.day);
    final difference = today.difference(targetDate);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays == -1) {
      return 'Tomorrow';
    } else if (difference.inDays < 0 && difference.inDays >= -7) {
      return 'In ${-difference.inDays} days';
    } else if (difference.inDays > 0 && difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays >= 7 && difference.inDays < 14) {
      return 'Last week';
    } else if (difference.inDays >= 14 && difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()} weeks ago';
    } else if (difference.inDays >= 30 && difference.inDays < 60) {
      return 'Last month';
    } else if (difference.inDays >= 60 && difference.inDays < 365) {
      return '${(difference.inDays / 30).floor()} months ago';
    } else if (difference.inDays >= 365) {
      return '${(difference.inDays / 365).floor()}y ago';
    } else if (difference.inDays <= -7) {
      return 'In ${(-difference.inDays / 7).floor()} weeks';
    } else {
      // Future dates more than a week away
      return 'Upcoming';
    }
  }

  /// Formats date with time context for scheduled content
  static String formatWithContext(DateTime date, {bool showTime = false}) {
    final relative = format(date);
    if (showTime && relative == 'Today') {
      final hour = date.hour;
      final period = hour >= 12 ? 'PM' : 'AM';
      final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
      return 'Today ${displayHour}:${date.minute.toString().padLeft(2, '0')} $period';
    }
    return relative;
  }
  
  /// Shows how long ago an update was made (for "last updated" displays)
  static String formatTimeSince(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return format(date);
    }
  }
}
