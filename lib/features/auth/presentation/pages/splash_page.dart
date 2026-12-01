import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_loading.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/router/app_routes.dart';
import '../../application/auth_controller.dart';
import '../../application/auth_state.dart';

/// Splash: memulihkan sesi dari secure storage + memverifikasi ke server.
class SplashPage extends ConsumerWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: switch (auth.status) {
              AuthStatus.sessionCheckFailed => _SessionCheckFailed(
                message: auth.errorMessage ?? 'Tidak dapat memverifikasi sesi.',
              ),
              _ => const _Brand(
                child: AppLoading(message: 'Memeriksa sesi...'),
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSpacing.formMaxWidth),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(color: scheme.primary.withValues(alpha: 0.12)),
            ),
            child: Image.asset('public/ubhi.webp', fit: BoxFit.contain),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            AppConstants.appName,
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            AppConstants.appTagline,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xl),
          child,
        ],
      ),
    );
  }
}

class _SessionCheckFailed extends ConsumerWidget {
  const _SessionCheckFailed({required this.message});

  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _Brand(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppErrorView(
            message: message,
            onRetry: () =>
                ref.read(authStateProvider.notifier).restoreSession(),
          ),
          TextButton(
            onPressed: () => context.go(AppRoutes.login),
            child: const Text('Ke Halaman Login'),
          ),
        ],
      ),
    );
  }
}
