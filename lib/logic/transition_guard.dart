// lib/logic/transition_guard.dart
// ignore_for_file: avoid_print

import '../models.dart';
import 'constants.dart';

class TransitionGuard {
  
  /// PROMPT 1: STATUS TRANSITION GUARD (CORE)
  /// Validates if a transition from [current] to [target] is allowed.
  static bool canTransition(
    ContentStatus current,
    ContentStatus target,
    Map<ContentStatus, int> counts,
  ) {
    // 6. OnHold Exception Logic (Always allowed in/out)
    if (target == ContentStatus.onHold) return true;
    if (current == ContentStatus.onHold) {
       // Reactivating: Re-evaluate blocking rules for the target state.
       // Treat it as if we are "entering" the target state from scratch or similar logic?
       // Prompt says: "Re-evaluate all blocking rules. If blocked -> show warning".
       // For this boolean guard, we'll check if the *destination* would be blocked 
       // if we were coming from the previous logical step. 
       // This is complex. Let's simplify: 
       // If moving FROM OnHold TO Idea (for example), check Idea limits.
       // If moving FROM OnHold TO Scripted, check Scripting blocks.
       // Just check the specific block reason for the target.
       return checkBlockReasonForTarget(target, counts) == BlockReason.none;
    }

    // Basic flow validation (One step forward/back)
    // We assume the caller handles the "step" logic (e.g. swipe right = next).
    // This function strictly checks "Blocking Rules".
    
    // Determine direction and validate flow is handled by UI/Swipe logic generally,
    // but here we enforce the *Conditions* for entering a state.

    final reason = checkBlockReasonForTarget(target, counts);
    return reason == BlockReason.none;
  }

  /// Helper to check blocking reason based on target state
  static BlockReason checkBlockReasonForTarget(
    ContentStatus target,
    Map<ContentStatus, int> counts,
  ) {
    int idea = counts[ContentStatus.idea] ?? 0;
    int scripted = counts[ContentStatus.scripted] ?? 0;
    int shot = counts[ContentStatus.shot] ?? 0;
    int editing = counts[ContentStatus.editing] ?? 0;
    int scheduled = counts[ContentStatus.scheduled] ?? 0;

    switch (target) {
      case ContentStatus.idea:
        // 1. Idea Intake Limit
        if (idea >= Limits.maxIdeaLimit) {
          return BlockReason.ideaLimitReached;
        }
        break;

      case ContentStatus.scripted:
        // 2. Scripting Block: Block Idea -> Scripted if Scripted > Shot + Editing
        if (scripted > (shot + editing)) {
          return BlockReason.scriptingBacklog;
        }
        break;

      case ContentStatus.shot:
        // 3. Shooting Pressure Rule: Block Scripted -> Shot if Shot > Editing + Scheduled
        if (shot > (editing + scheduled)) {
          return BlockReason.shootingBacklog;
        }
        break;

      case ContentStatus.editing:
        // 4. Editing Saturation Rule: Block... if Editing > Max
        if (editing > Limits.maxEditingQueue) {
          return BlockReason.editingSaturation;
        }
        break;

      case ContentStatus.scheduled:
        // 5. Scheduling Buffer Rule: Block Editing -> Scheduled if Scheduled >= Max
        if (scheduled >= Limits.maxScheduleBuffer) {
          return BlockReason.scheduleBufferFull;
        }
        break;

      default:
        return BlockReason.none;
    }
    
    return BlockReason.none;
  }


  /// PROMPT 4: DASHBOARD VISUAL STATE LOGIC
  static DashboardState evaluateDashboardState(Map<ContentStatus, int> counts) {
    // Check for any hard blocks
    if (_checkAnyBlock(counts)) {
      return DashboardState.blocked;
    }

    // Check for Warnings (80% of limits)
    if (_checkNearLimit(counts)) {
      return DashboardState.warning;
    }

    return DashboardState.normal;
  }

  static bool _checkAnyBlock(Map<ContentStatus, int> counts) {
    // Naive check: if we tried to move *into* any state right now, would it fail?
    // Actually, "If any block is active" usually means "Is any bottleneck currently exceeded?"
    // Let's check the static rules against current counts.
    
    int idea = counts[ContentStatus.idea] ?? 0;
    int scripted = counts[ContentStatus.scripted] ?? 0;
    int shot = counts[ContentStatus.shot] ?? 0;
    int editing = counts[ContentStatus.editing] ?? 0;
    int scheduled = counts[ContentStatus.scheduled] ?? 0;

    if (idea >= Limits.maxIdeaLimit) return true;
    if (scripted > (shot + editing)) return true;
    if (shot > (editing + scheduled)) return true;
    if (editing > Limits.maxEditingQueue) return true;
    if (scheduled >= Limits.maxScheduleBuffer) return true;

    return false;
  }

  static bool _checkNearLimit(Map<ContentStatus, int> counts) {
    int idea = counts[ContentStatus.idea] ?? 0;
    int editing = counts[ContentStatus.editing] ?? 0;
    int scheduled = counts[ContentStatus.scheduled] ?? 0;

    if (idea >= Limits.maxIdeaLimit * 0.8) return true;
    if (editing >= Limits.maxEditingQueue * 0.8) return true;
    if (scheduled >= Limits.maxScheduleBuffer * 0.8) return true;
    
    return false;
  }
}

/// PROMPT 3: UI FEEDBACK DISPATCHER
class FeedbackDispatcher {
  static UIFeedback getFeedbackForBlock(BlockReason reason) {
    switch (reason) {
      case BlockReason.ideaLimitReached:
        return UIFeedback(
          message: "Idea pool is full. Start scripting!",
          actionLabel: "Go to Scripting",
          isBlocked: true,
        );
      case BlockReason.scriptingBacklog:
        return UIFeedback(
          message: "Too many scripts waiting. Go shoot something.",
          actionLabel: "Start Shooting",
          isBlocked: true,
        );
      case BlockReason.shootingBacklog:
        return UIFeedback(
          message: "Footage piling up. Edit before shooting more.",
          actionLabel: "Start Editing",
          isBlocked: true,
        );
      case BlockReason.editingSaturation:
        return UIFeedback(
          message: "Editing queue is full. Schedule or publish.",
          actionLabel: "Schedule Now",
          isBlocked: true,
        );
      case BlockReason.scheduleBufferFull:
        return UIFeedback(
          message: "Schedule buffer full. Wait for posts to go live.",
          actionLabel: "Check Calendar",
          isBlocked: true,
        );
      case BlockReason.none:
        return UIFeedback(
          message: "",
          actionLabel: "",
          isBlocked: false,
        );
    }
  }
}
