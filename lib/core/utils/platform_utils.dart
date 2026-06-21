import 'package:flutter/foundation.dart';

/// Platform detection and mobile containment utilities
class PlatformUtils {
  /// Returns true if running on a mobile browser (responsive width check not included here)
  static bool get isMobileWeb {
    if (!kIsWeb) return false;
    // Check user agent for mobile browsers
    return _isMobileUserAgent;
  }
  
  /// Returns true if editing should be allowed on this platform
  static bool get isEditingEnabled {
    // Desktop: full editing
    // Mobile: view-only (temporarily blocked)
    return !isMobileWeb;
  }
  
  /// Check user agent for mobile indicators
  static bool get _isMobileUserAgent {
    // On web, we can check via dart:html but that's not available in all contexts
    // For now, we use a simple heuristic based on defaultTargetPlatform
    // This will be enhanced with actual user agent checking
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
        return true;
      case TargetPlatform.windows:
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return false;
    }
  }
  
  /// Show a message when mobile editing is attempted
  static String get mobileEditingMessage => 
      'Editing is optimized for desktop.\nView mode active on mobile.';
  
  /// Log navigation timing for debugging
  static void logNavigationStart(String source) {
    final now = DateTime.now();
    debugPrint('🔵 NAV START: $source at ${now.toIso8601String()}');
    _navigationStarts[source] = now;
  }
  
  static void logNavigationEnd(String source) {
    final end = DateTime.now();
    final start = _navigationStarts[source];
    if (start != null) {
      final duration = end.difference(start);
      debugPrint('🟢 NAV COMPLETE: $source in ${duration.inMilliseconds}ms');
      _navigationStarts.remove(source);
      
      // Warn if navigation took too long
      if (duration.inMilliseconds > 500) {
        debugPrint('⚠️ SLOW NAV: $source took ${duration.inMilliseconds}ms (>500ms threshold)');
      }
    } else {
      debugPrint('🟢 NAV COMPLETE: $source (no start recorded)');
    }
  }
  
  static final Map<String, DateTime> _navigationStarts = {};
}
