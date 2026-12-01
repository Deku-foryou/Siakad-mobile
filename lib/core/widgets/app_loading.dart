import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import 'app_widgets.dart';

/// Indikator loading standar aplikasi.
class AppLoading extends StatelessWidget {
  const AppLoading({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return AppLoadingState(message: message);
  }
}

/// Placeholder skeleton untuk daftar/kartu saat memuat.
class AppListSkeleton extends StatelessWidget {
  const AppListSkeleton({super.key, this.items = 3});

  final int items;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.gutter),
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: items,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, _) => const InfoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(height: 14, width: 140),
            SizedBox(height: AppSpacing.xs),
            SkeletonBox(height: 12),
            SizedBox(height: 6),
            SkeletonBox(height: 12, width: 220),
          ],
        ),
      ),
    );
  }
}
