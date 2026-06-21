import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../core/utils/platform_utils.dart';

/// A gate widget that shows view-only message on mobile
/// Wrap around editing controls to disable on mobile
class MobileEditingGate extends StatelessWidget {
  final Widget child;
  final Widget? mobileReplacement;
  final bool showBanner;

  const MobileEditingGate({
    super.key,
    required this.child,
    this.mobileReplacement,
    this.showBanner = true,
  });

  @override
  Widget build(BuildContext context) {
    if (PlatformUtils.isEditingEnabled) {
      return child;
    }

    // Mobile view-only mode
    return mobileReplacement ?? _buildMobileBanner(context);
  }

  Widget _buildMobileBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.amber.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.monitor, color: Colors.amber.withOpacity(0.8), size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Desktop Recommended',
                  style: TextStyle(
                    color: Colors.amber.shade200,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Editing is optimized for larger screens.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A simple inline indicator for mobile view-only mode
class MobileViewOnlyBadge extends StatelessWidget {
  const MobileViewOnlyBadge({super.key});

  @override
  Widget build(BuildContext context) {
    if (PlatformUtils.isEditingEnabled) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.amber.withOpacity(0.15),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.eye, size: 12, color: Colors.amber.withOpacity(0.8)),
          const SizedBox(width: 4),
          Text(
            'View Only',
            style: TextStyle(
              fontSize: 10,
              color: Colors.amber.withOpacity(0.8),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
