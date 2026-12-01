import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';

/// Brand block auth: logo mark, nama aplikasi, dan tagline.
class AuthBrand extends StatelessWidget {
  const AuthBrand({super.key, this.compact = false, this.onDark = false});

  final bool compact;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final titleColor = onDark ? scheme.onInverseSurface : scheme.onSurface;
    final subtitleColor = onDark
        ? scheme.onInverseSurface.withValues(alpha: 0.66)
        : scheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: compact
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 52 : 56,
          height: compact ? 52 : 56,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: scheme.primary.withValues(alpha: 0.12)),
          ),
          child: Image.asset('public/ubhi.webp', fit: BoxFit.contain),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'SIAKAD Mobile',
          textAlign: compact ? TextAlign.center : TextAlign.start,
          style: textTheme.headlineMedium?.copyWith(
            color: titleColor,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Sistem Informasi Akademik',
          textAlign: compact ? TextAlign.center : TextAlign.start,
          style: textTheme.bodySmall?.copyWith(color: subtitleColor),
        ),
      ],
    );
  }
}
