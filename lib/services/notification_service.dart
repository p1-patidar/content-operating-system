import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/error_handling/app_error.dart';

enum ActivityStatus { running, success, failure }
enum NotificationType { error, success, info }


class ActivityItem {
  final String id;
  final String label;
  final DateTime startTime;
  DateTime? endTime;
  ActivityStatus status;
  AppError? error;

  ActivityItem({
    required this.id,
    required this.label,
    required this.startTime,
    this.status = ActivityStatus.running,
  });
}

class NotificationItem {
  final String message;
  final NotificationType type;
  final Duration? duration;
  final Function? onDismiss;

  NotificationItem({
    required this.message,
    required this.type,
    this.duration,
    this.onDismiss,
  });
}

class NotificationService {
  // Singleton instance
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  // State
  final List<ActivityItem> _history = [];
  final StreamController<AppError> _errorStream = StreamController<AppError>.broadcast();
  final StreamController<List<ActivityItem>> _activityStream = StreamController<List<ActivityItem>>.broadcast();

  // Expose Streams
  Stream<AppError> get errorStream => _errorStream.stream;
  Stream<List<ActivityItem>> get activityStream => _activityStream.stream;
  List<ActivityItem> get history => List.unmodifiable(_history);

  // --- API ---

  /// Logs a new background activity
  String startActivity(String label) {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final item = ActivityItem(id: id, label: label, startTime: DateTime.now());
    _history.insert(0, item); // Newest first
    _emitActivityUpdate();
    return id;
  }

  /// Updates an existing activity to Success
  void endActivity(String id, {bool success = true}) {
    final index = _history.indexWhere((i) => i.id == id);
    if (index != -1) {
      _history[index].endTime = DateTime.now();
      _history[index].status = success ? ActivityStatus.success : ActivityStatus.failure;
      _emitActivityUpdate();
    }
  }

  /// Reports an error (associated with an activity or standalone)
  void notifyError(dynamic error, {String? activityId, String? context}) {
    AppError appError;
    if (error is AppError) {
      appError = error;
    } else {
      appError = AppError.fromException(error);
    }

    // Attach to activity if ID provided
    if (activityId != null) {
      final index = _history.indexWhere((i) => i.id == activityId);
      if (index != -1) {
        _history[index].error = appError;
        _history[index].status = ActivityStatus.failure;
        _history[index].endTime ??= DateTime.now();
      }
    } else if (context != null) {
       // Create a "standalone" failure log if no running activity exists
       final id = DateTime.now().millisecondsSinceEpoch.toString();
       final item = ActivityItem(
         id: id, 
         label: context, 
         startTime: DateTime.now(),
         status: ActivityStatus.failure
       )..endTime = DateTime.now()..error = appError;
       _history.insert(0, item);
    }
    
    _emitActivityUpdate();
    _emitActivityUpdate();
    _errorStream.add(appError); // Emit for Toast
    
    // Also show in global overlay
    showOverlay(
      message: appError.message,
      type: NotificationType.error,
    );
  }

  // --- Overlay API ---
  final ValueNotifier<NotificationItem?> overlayNotifier = ValueNotifier<NotificationItem?>(null);

  void showOverlay({
    required String message,
    NotificationType type = NotificationType.info,
    Duration? duration,
    Function? onDismiss,
  }) {
    overlayNotifier.value = NotificationItem(
      message: message,
      type: type,
      duration: duration ?? const Duration(seconds: 4),
      onDismiss: onDismiss,
    );
  }

  void dismissOverlay() {
    overlayNotifier.value = null;
  }

  void _emitActivityUpdate() {
    _activityStream.add(_history);
  }
  
  void dispose() {
    _errorStream.close();
    _activityStream.close();
  }
}
