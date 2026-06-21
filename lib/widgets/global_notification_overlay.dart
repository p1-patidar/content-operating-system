import 'dart:async';
import 'package:flutter/material.dart';
import '../services/notification_service.dart';
import '../core/constants/app_theme.dart';

class GlobalNotificationOverlay extends StatefulWidget {
  final Widget child;

  const GlobalNotificationOverlay({super.key, required this.child});

  @override
  State<GlobalNotificationOverlay> createState() => _GlobalNotificationOverlayState();
}

class _GlobalNotificationOverlayState extends State<GlobalNotificationOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _slideAnimation;
  NotificationItem? _currentItem;
  Timer? _autoDismissTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _slideAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    NotificationService().overlayNotifier.addListener(_handleNotificationChange);
  }

  void _handleNotificationChange() {
    final newItem = NotificationService().overlayNotifier.value;
    
    _autoDismissTimer?.cancel();

    if (newItem != null) {
      setState(() {
        _currentItem = newItem;
      });
      _controller.forward();

      // Auto dismiss if duration is set
      if (newItem.duration != null) {
        _autoDismissTimer = Timer(newItem.duration!, () {
          _dismiss();
        });
      }
    } else {
      // Reverse animation then clear item
      _controller.reverse().then((_) {
        if (mounted && NotificationService().overlayNotifier.value == null) {
          setState(() {
            _currentItem = null;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    NotificationService().overlayNotifier.removeListener(_handleNotificationChange);
    _controller.dispose();
    _autoDismissTimer?.cancel();
    super.dispose();
  }

  void _dismiss() {
    final item = _currentItem;
    item?.onDismiss?.call();
    NotificationService().dismissOverlay();
  }

  Color _getBackgroundColor(NotificationType type) {
    switch (type) {
      case NotificationType.error:
        return AppTheme.surfaceError;
      case NotificationType.success:
        return const Color(0xFF1B5E20); // Green-900 equivalent
      case NotificationType.info:
      default:
        return AppTheme.surfaceCards;
    }
  }

  Color _getBorderColor(NotificationType type) {
    switch (type) {
      case NotificationType.error:
        return AppTheme.primaryError;
      case NotificationType.success:
        return const Color(0xFF4CAF50); // Green-500
      case NotificationType.info:
      default:
        return AppTheme.primaryAccent;
    }
  }

  IconData _getIcon(NotificationType type) {
    switch (type) {
      case NotificationType.error:
        return Icons.error_outline;
      case NotificationType.success:
        return Icons.check_circle_outline;
      case NotificationType.info:
      default:
        return Icons.info_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
             if (_controller.value == 0 && _currentItem == null) {
               return const SizedBox.shrink();
             }
             
             final item = _currentItem;
             if (item == null) return const SizedBox.shrink();

             return Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: SafeArea(
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, -1),
                    end: Offset.zero,
                  ).animate(_slideAnimation),
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: _getBackgroundColor(item.type),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _getBorderColor(item.type).withOpacity(0.5),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _getIcon(item.type),
                            color: _getBorderColor(item.type),
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item.message,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          IconButton(
                            onPressed: _dismiss,
                            icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            tooltip: 'Dismiss',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }
        ),
      ],
    );
  }
}
