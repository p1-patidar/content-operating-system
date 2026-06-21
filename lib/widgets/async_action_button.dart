import 'package:flutter/material.dart';
import '../services/notification_service.dart';

class AsyncActionButton extends StatefulWidget {
  final Future<void> Function() onPressed;
  final Widget child;
  final String actionLabel; // For logs e.g. "Save Content"
  final ButtonStyle? style;
  final Widget? icon;

  const AsyncActionButton({
    super.key,
    required this.onPressed,
    required this.child,
    required this.actionLabel,
    this.style,
    this.icon,
  });

  @override
  State<AsyncActionButton> createState() => _AsyncActionButtonState();
}

class _AsyncActionButtonState extends State<AsyncActionButton> {
  bool _isLoading = false;

  Future<void> _handlePress() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);
    final activityId = NotificationService().startActivity(widget.actionLabel);

    try {
      await widget.onPressed();
      NotificationService().endActivity(activityId, success: true);
    } catch (e) {
      NotificationService().notifyError(e, activityId: activityId);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = _isLoading
        ? const SizedBox(
            width: 16, 
            height: 16, 
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)
          )
        : widget.child;

    if (widget.icon != null && !_isLoading) {
       return ElevatedButton.icon(
         onPressed: _handlePress,
         icon: widget.icon!,
         label: content,
         style: widget.style,
       );
    }

    return ElevatedButton(
      onPressed: _handlePress,
      style: widget.style,
      child: content,
    );
  }
}
