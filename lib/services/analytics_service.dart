import '../models.dart';
import 'package:intl/intl.dart';

class AnalyticsService {
  
  // --- Funnel Analytics ---

  static Map<String, int> getFunnelData(List<ContentItem> items) {
    int planning = 0;
    int production = 0;
    int live = 0;

    for (var item in items) {
      switch (item.status) {
        case ContentStatus.idea:
        case ContentStatus.scripted:
        case ContentStatus.onHold:
          planning++;
          break;
        case ContentStatus.shot:
        case ContentStatus.editing:
        case ContentStatus.edited:
          production++;
          break;
        case ContentStatus.scheduled:
        case ContentStatus.live:
        case ContentStatus.published:
        case ContentStatus.completed:
          live++;
          break;
      }
    }

    return {
      'Planning': planning,
      'Production': production,
      'Live': live,
    };
  }

  static double getConversionRate(List<ContentItem> items) {
    if (items.isEmpty) return 0.0;
    final data = getFunnelData(items);
    final total = items.length;
    final live = data['Live'] ?? 0;
    return (live / total) * 100;
  }

  // --- Habit Analytics (Consistency) ---

  // Returns list of counts for the last [weeks] weeks.
  // Index 0 = Current Week (This week so far)
  // Index 1 = Last Week
  // ...
  static List<WeeklyDatapoint> getConsistencyData(List<ContentItem> items, {int weeks = 12}) {
    final now = DateTime.now();
    // Normalize to start of current week (Monday)
    final currentWeekStart = now.subtract(Duration(days: now.weekday - 1));
    final startDate = currentWeekStart.subtract(Duration(days: 7 * (weeks - 1)));

    // Initialize map with all weeks
    Map<String, int> weeklyCounts = {};
    for (int i = 0; i < weeks; i++) {
       final weekStart = startDate.add(Duration(days: 7 * i));
       final key = _getWeekKey(weekStart);
       weeklyCounts[key] = 0;
    }

    // Filter for Live/Completed items
    final publishedItems = items.where((i) => 
      i.status == ContentStatus.live || 
      i.status == ContentStatus.completed || 
      (i.scheduledDate != null && i.scheduledDate!.isBefore(now))
    ).toList();

    // Bucket items
    for (var item in publishedItems) {
      // Use scheduledDate if available, else updatedAt (approximation for live date)
      final date = item.scheduledDate ?? item.updatedAt;
      if (date.isAfter(startDate.subtract(const Duration(days: 1)))) {
        final key = _getWeekKey(date);
        if (weeklyCounts.containsKey(key)) {
          weeklyCounts[key] = (weeklyCounts[key] ?? 0) + 1;
        }
      }
    }

    // Convert to List
    List<WeeklyDatapoint> result = [];
    final sortedKeys = weeklyCounts.keys.toList()..sort(); // String sort YYYY-WW works
    
    for (var key in sortedKeys) {
       result.add(WeeklyDatapoint(weekLabel: _formatWeekLabel(key), count: weeklyCounts[key]!));
    }
    
    return result;
  }
  
  static String _getWeekKey(DateTime date) {
    // ISO-8601 Week Numbering roughly
    // Just using Year-WeekOfYear for simple bucketing
    // Need a robust way to get start of week key
    final startOfWeek = date.subtract(Duration(days: date.weekday - 1));
    return "${startOfWeek.year}-${startOfWeek.month.toString().padLeft(2, '0')}-${startOfWeek.day.toString().padLeft(2, '0')}";
  }
  
  static String _formatWeekLabel(String key) {
    // Key is "2024-01-22"
    final date = DateTime.parse(key);
    return DateFormat('MMM d').format(date);
  }

  /// Returns current streak of consecutive weeks meeting the target goal
  static int getStreak(List<ContentItem> items, {int target = 3}) {
    final weeklyData = getConsistencyData(items);
    if (weeklyData.isEmpty) return 0;
    
    int streak = 0;
    // Start from most recent week and count backwards
    for (int i = weeklyData.length - 1; i >= 0; i--) {
      if (weeklyData[i].count >= target) {
        streak++;
      } else {
        break; // Streak broken
      }
    }
    return streak;
  }

  /// Returns overall completion percentage (how many items reached live/completed)
  static double getCompletionPercentage(List<ContentItem> items) {
    if (items.isEmpty) return 0.0;
    final completed = items.where((i) => 
      i.status == ContentStatus.live || 
      i.status == ContentStatus.completed
    ).length;
    return (completed / items.length) * 100;
  }
}

class WeeklyDatapoint {
  final String weekLabel; // e.g. "Jan 22"
  final int count;

  WeeklyDatapoint({required this.weekLabel, required this.count});
}
