import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Pulsing rectangular placeholder matching DESIGN.md warm neutral surfaces.
class SkeletonBox extends StatefulWidget {
  final double? width;
  final double height;
  final double borderRadius;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Color?> _colorAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _colorAnimation = ColorTween(
      begin: AppTheme.surface1,
      end: const Color(0xFFEBEAE6),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _colorAnimation,
      builder: (_, __) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: _colorAnimation.value ?? AppTheme.surface1,
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

/// Skeleton list rows mimicking MockupListRow / transaction rows.
class SkeletonListCard extends StatelessWidget {
  final int itemCount;

  const SkeletonListCard({super.key, this.itemCount = 3});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.surface1,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border, width: 0.5),
      ),
      child: Column(
        children: List.generate(itemCount, (index) {
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: index == itemCount - 1
                ? null
                : const BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppTheme.border, width: 0.5)),
                  ),
            child: const Row(
              children: [
                SkeletonBox(width: 34, height: 34, borderRadius: 17),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 140, height: 13, borderRadius: 4),
                      SizedBox(height: 6),
                      SkeletonBox(width: 84, height: 10, borderRadius: 4),
                    ],
                  ),
                ),
                SizedBox(width: 12),
                SkeletonBox(width: 72, height: 14, borderRadius: 4),
              ],
            ),
          );
        }),
      ),
    );
  }
}

/// Skeleton hero banner matching MockupHeroCard (12px radius).
class SkeletonHeroCard extends StatelessWidget {
  const SkeletonHeroCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const SkeletonBox(
      width: double.infinity,
      height: 120,
      borderRadius: 12,
    );
  }
}

/// Generic rounded skeleton card block matching MockupCard (10px radius).
class SkeletonCard extends StatelessWidget {
  final double height;

  const SkeletonCard({super.key, this.height = 96});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface1,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border, width: 0.5),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SkeletonBox(width: 150, height: 14, borderRadius: 4),
          SizedBox(height: 10),
          SkeletonBox(width: double.infinity, height: 12, borderRadius: 4),
          SizedBox(height: 8),
          SkeletonBox(width: 190, height: 12, borderRadius: 4),
        ],
      ),
    );
  }
}
