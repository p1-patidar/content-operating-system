// lib/logic/constants.dart

class Limits {
  // 1. Idea Intake Limit
  static const int maxIdeaLimit = 50; 

  // 4. Editing Saturation Rule (Editing > SCHEDULED_LIMIT)
  // Note: The prompt implies a specific limit for editing or scheduled. 
  // "Block ... If Editing > SCHEDULED_LIMIT". 
  // Assuming this is a typo in the prompt and it meant "Editing Limit" or similar, 
  // but prompt says "Editing > SCHEDULED_LIMIT". 
  // Let's define reasonable defaults based on the "bottleneck" concept.
  static const int maxEditingQueue = 5; 
  
  // 5. Scheduling Buffer Rule
  static const int maxScheduleBuffer = 10;
}

enum BlockReason {
  none,
  ideaLimitReached,     // statusCounts.Idea > MAX_IDEA_LIMIT
  scriptingBacklog,     // Scripted > Shot + Editing
  shootingBacklog,      // Shot > Editing + Scheduled
  editingSaturation,    // Editing > SCHEDULED_LIMIT (or maxEditingQueue)
  scheduleBufferFull,   // Scheduled >= MAX_SCHEDULE_BUFFER
}

enum DashboardState {
  normal,
  warning,
  blocked,
}

class UIFeedback {
  final String message;
  final String actionLabel;
  final Function()? onAction; // Action callback or target identifier
  final bool isBlocked;

  UIFeedback({
    required this.message,
    required this.actionLabel,
    this.onAction,
    this.isBlocked = false,
  });
}
