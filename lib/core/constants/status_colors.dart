import 'package:flutter/material.dart';
import '../../models.dart';

class StatusColors {
  // Text Colors
  static const Color idea = Color(0xFF9E9E9E); // Grey
  static const Color scripted = Color(0xFFFF9800); // Orange
  static const Color shot = Color(0xFF2196F3); // Blue
  static const Color editing = Color(0xFF9C27B0); // Purple
  static const Color edited = Color(0xFF00BCD4); // Cyan
  static const Color scheduled = Color(0xFF4CAF50); // Green
  static const Color live = Color(0xFFE91E63); // Pink
  static const Color completed = Color(0xFF673AB7); // Deep Purple
  static const Color onHold = Color(0xFF607D8B); // Blue Grey
  
  static Color getTextColor(ContentStatus status) {
    switch (status) {
      case ContentStatus.idea: return idea;
      case ContentStatus.scripted: return scripted;
      case ContentStatus.shot: return shot;
      case ContentStatus.editing: return editing;
      case ContentStatus.edited: return edited;
      case ContentStatus.scheduled: return scheduled;
      case ContentStatus.live: return live;
      case ContentStatus.published: return live; // Same as live
      case ContentStatus.completed: return completed;
      case ContentStatus.onHold: return onHold;
    }
  }

  static Color getBackgroundColor(ContentStatus status) {
    return getTextColor(status).withOpacity(0.15);
  }

  static IconData getIcon(ContentStatus status) {
    switch (status) {
      case ContentStatus.idea: return Icons.lightbulb_outline;
      case ContentStatus.scripted: return Icons.description_outlined;
      case ContentStatus.shot: return Icons.camera_alt_outlined;
      case ContentStatus.editing: return Icons.movie_creation_outlined;
      case ContentStatus.edited: return Icons.check_circle_outline;
      case ContentStatus.scheduled: return Icons.calendar_today_outlined;
      case ContentStatus.live: return Icons.public;
      case ContentStatus.published: return Icons.public; // Same as live
      case ContentStatus.completed: return Icons.done_all;
      case ContentStatus.onHold: return Icons.pause_circle_outline;
    }
  }

  static Color getPlatformColor(PlatformType type) {
    switch (type) {
      case PlatformType.youtube: return const Color(0xFFFF0000);
      case PlatformType.instagram: return const Color(0xFFC13584);
      case PlatformType.x: return const Color(0xFFAAB8C2); // Classic X/Twitter grey-blue (or white on dark)
      case PlatformType.linkedin: return const Color(0xFF0077B5);
    }
  }
}
