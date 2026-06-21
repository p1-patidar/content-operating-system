import 'package:flutter/material.dart';

/// A shimmer loading skeleton widget for elegant loading states.
/// Use instead of CircularProgressIndicator for content-shaped loading.
class ShimmerSkeleton extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
  final bool isCircle;

  const ShimmerSkeleton({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.borderRadius = 8,
    this.isCircle = false,
  });

  /// Creates a text-line skeleton
  factory ShimmerSkeleton.text({double width = 120, double height = 14}) =>
      ShimmerSkeleton(width: width, height: height, borderRadius: 4);

  /// Creates a circular avatar skeleton
  factory ShimmerSkeleton.circle({double size = 40}) =>
      ShimmerSkeleton(width: size, height: size, isCircle: true);

  /// Creates a card skeleton
  factory ShimmerSkeleton.card({double height = 80}) =>
      ShimmerSkeleton(height: height, borderRadius: 12);

  @override
  State<ShimmerSkeleton> createState() => _ShimmerSkeletonState();
}

class _ShimmerSkeletonState extends State<ShimmerSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    _animation = Tween<double>(begin: -2, end: 2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.isCircle
                ? null
                : BorderRadius.circular(widget.borderRadius),
            shape: widget.isCircle ? BoxShape.circle : BoxShape.rectangle,
            gradient: LinearGradient(
              begin: Alignment(_animation.value - 1, 0),
              end: Alignment(_animation.value, 0),
              colors: [
                Colors.white.withOpacity(0.05),
                Colors.white.withOpacity(0.12),
                Colors.white.withOpacity(0.05),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A preconfigured list item skeleton for dashboard/content lists
class ListItemSkeleton extends StatelessWidget {
  const ListItemSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          ShimmerSkeleton.circle(size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerSkeleton.text(width: 140),
                const SizedBox(height: 8),
                ShimmerSkeleton.text(width: 80, height: 10),
              ],
            ),
          ),
          ShimmerSkeleton.text(width: 50, height: 24),
        ],
      ),
    );
  }
}

/// A content card skeleton for platform detail lists
class ContentCardSkeleton extends StatelessWidget {
  const ContentCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ShimmerSkeleton.text(width: 60, height: 20),
              const Spacer(),
              ShimmerSkeleton.text(width: 80, height: 16),
            ],
          ),
          const SizedBox(height: 12),
          ShimmerSkeleton.text(width: double.infinity),
          const SizedBox(height: 8),
          ShimmerSkeleton.text(width: 200, height: 12),
        ],
      ),
    );
  }
}
