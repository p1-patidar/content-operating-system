import 'package:flutter/material.dart';
import 'dart:async';

/// Save state for the auto-save indicator
enum SaveState {
  idle,      // No changes
  saving,    // Currently saving
  saved,     // All changes saved
  error,     // Failed to save
}

/// A compact auto-save status indicator
/// Shows: "Saving..." → "All changes saved ✓" → "Couldn't save. Retry"
class AutoSaveIndicator extends StatelessWidget {
  final SaveState state;
  final VoidCallback? onRetry;
  final DateTime? lastSaved;

  const AutoSaveIndicator({
    super.key,
    required this.state,
    this.onRetry,
    this.lastSaved,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: _buildContent(),
    );
  }

  Widget _buildContent() {
    switch (state) {
      case SaveState.idle:
        return const SizedBox.shrink();
        
      case SaveState.saving:
        return Row(
          key: const ValueKey('saving'),
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                valueColor: AlwaysStoppedAnimation(Colors.white.withOpacity(0.5)),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              'Saving...',
              style: TextStyle(
                fontSize: 11,
                color: Colors.white.withOpacity(0.5),
              ),
            ),
          ],
        );
        
      case SaveState.saved:
        return Row(
          key: const ValueKey('saved'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_outline,
              size: 14,
              color: Colors.greenAccent.withOpacity(0.7),
            ),
            const SizedBox(width: 4),
            Text(
              'Saved ✓',
              style: TextStyle(
                fontSize: 11,
                color: Colors.greenAccent.withOpacity(0.7),
              ),
            ),
          ],
        );
        
      case SaveState.error:
        return GestureDetector(
          onTap: onRetry,
          child: Row(
            key: const ValueKey('error'),
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 14,
                color: Colors.redAccent.withOpacity(0.8),
              ),
              const SizedBox(width: 4),
              Text(
                "Couldn't save. Tap to retry",
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.redAccent.withOpacity(0.8),
                ),
              ),
            ],
          ),
        );
    }
  }
}

/// Controller for managing auto-save state with debouncing
class AutoSaveController extends ChangeNotifier {
  SaveState _state = SaveState.idle;
  Timer? _debounceTimer;
  DateTime? _lastSaved;
  
  SaveState get state => _state;
  DateTime? get lastSaved => _lastSaved;
  
  /// Call this when user starts typing
  void onTextChanged() {
    _debounceTimer?.cancel();
    _state = SaveState.saving;
    notifyListeners();
  }
  
  /// Call this after debounce period, before actual save
  void startSaving() {
    _state = SaveState.saving;
    notifyListeners();
  }
  
  /// Call this after successful save
  void markSaved() {
    _state = SaveState.saved;
    _lastSaved = DateTime.now();
    notifyListeners();
    
    // Auto-hide after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      if (_state == SaveState.saved) {
        _state = SaveState.idle;
        notifyListeners();
      }
    });
  }
  
  /// Call this on save failure
  void markError() {
    _state = SaveState.error;
    notifyListeners();
  }
  
  /// Reset to idle state
  void reset() {
    _state = SaveState.idle;
    _debounceTimer?.cancel();
    notifyListeners();
  }
  
  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
