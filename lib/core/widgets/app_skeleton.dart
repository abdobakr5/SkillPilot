import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AppSkeletonBox extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const AppSkeletonBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  State<AppSkeletonBox> createState() => _AppSkeletonBoxState();
}

class _AppSkeletonBoxState extends State<AppSkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final color = Color.lerp(
          AppColors.surfaceCard,
          AppColors.surfaceElevated,
          _controller.value,
        );
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
          ),
        );
      },
    );
  }
}

class AppAnalysisSkeleton extends StatelessWidget {
  final String? statusTitle;
  final String? statusSubtitle;

  const AppAnalysisSkeleton({
    super.key,
    this.statusTitle,
    this.statusSubtitle,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (statusTitle != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColors.primaryLight,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          statusTitle!,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (statusSubtitle != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            statusSubtitle!,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ] else ...[
            const AppSkeletonBox(height: 96, borderRadius: 18),
            const SizedBox(height: 16),
          ],
          const Row(
            children: [
              Expanded(child: AppSkeletonBox(height: 68, borderRadius: 14)),
              SizedBox(width: 8),
              Expanded(child: AppSkeletonBox(height: 68, borderRadius: 14)),
              SizedBox(width: 8),
              Expanded(child: AppSkeletonBox(height: 68, borderRadius: 14)),
              SizedBox(width: 8),
              Expanded(child: AppSkeletonBox(height: 68, borderRadius: 14)),
            ],
          ),
          const SizedBox(height: 18),
          const AppSkeletonBox(width: 140, height: 14, borderRadius: 6),
          const SizedBox(height: 12),
          const AppSkeletonBox(height: 112, borderRadius: 16),
          const SizedBox(height: 12),
          const AppSkeletonBox(height: 112, borderRadius: 16),
          const SizedBox(height: 12),
          const AppSkeletonBox(height: 112, borderRadius: 16),
        ],
      ),
    );
  }
}

class AppListSkeleton extends StatelessWidget {
  final int itemCount;
  final double itemHeight;

  const AppListSkeleton({
    super.key,
    this.itemCount = 4,
    this.itemHeight = 110,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      separatorBuilder: (context, index) => const SizedBox(height: 14),
      itemBuilder: (context, index) => AppSkeletonBox(
        height: itemHeight,
        borderRadius: 16,
      ),
    );
  }
}
