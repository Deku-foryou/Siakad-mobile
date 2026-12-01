import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../application/auth_controller.dart';
import '../../application/auth_state.dart';
import '../widgets/auth_brand.dart';

/// Halaman login. Fokus pada autentikasi dasar yang aman sesuai kontrak
/// backend (`POST /auth/login`). Role ditentukan backend, bukan pengguna.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await ref
        .read(authStateProvider.notifier)
        .login(
          username: _usernameController.text,
          password: _passwordController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final fieldErrors = _mergedFieldErrors(auth);

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            if (wide) {
              return Row(
                children: [
                  const Expanded(flex: 5, child: _LoginAside()),
                  Expanded(
                    flex: 4,
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.xxl),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: AppSpacing.formMaxWidth,
                          ),
                          child: _LoginForm(
                            auth: auth,
                            formKey: _formKey,
                            usernameController: _usernameController,
                            passwordController: _passwordController,
                            obscurePassword: _obscurePassword,
                            onTogglePassword: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            onSubmit: _submit,
                            fieldErrors: fieldErrors,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }

            return Center(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xl,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSpacing.formMaxWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AuthBrand(compact: true),
                      const SizedBox(height: AppSpacing.xl),
                      _LoginForm(
                        auth: auth,
                        formKey: _formKey,
                        usernameController: _usernameController,
                        passwordController: _passwordController,
                        obscurePassword: _obscurePassword,
                        onTogglePassword: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        onSubmit: _submit,
                        fieldErrors: fieldErrors,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Map<String, List<String>> _mergedFieldErrors(AuthState auth) =>
      auth.fieldErrors;
}

class _LoginForm extends ConsumerWidget {
  const _LoginForm({
    required this.auth,
    required this.formKey,
    required this.usernameController,
    required this.passwordController,
    required this.obscurePassword,
    required this.onTogglePassword,
    required this.onSubmit,
    required this.fieldErrors,
  });

  final AuthState auth;
  final GlobalKey<FormState> formKey;
  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final VoidCallback onTogglePassword;
  final Future<void> Function() onSubmit;
  final Map<String, List<String>> fieldErrors;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Form(
      key: formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Masuk ke akun Anda',
            style: textTheme.titleLarge?.copyWith(letterSpacing: -0.2),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Gunakan akun yang diberikan sekolah.',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (auth.notice != null) ...[
            AppBanner(
              message: auth.notice!,
              tone: BannerTone.info,
              onDismiss: () =>
                  ref.read(authStateProvider.notifier).clearNotice(),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (auth.errorMessage != null) ...[
            AppBanner(
              message: _errorWithFields(auth.errorMessage!, fieldErrors),
              tone: BannerTone.error,
              onDismiss: () =>
                  ref.read(authStateProvider.notifier).clearError(),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          TextFormField(
            controller: usernameController,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.none,
            keyboardType: TextInputType.text,
            autocorrect: false,
            enableSuggestions: false,
            autofillHints: const [AutofillHints.username],
            decoration: const InputDecoration(
              labelText: 'Username',
              hintText: 'Masukkan username',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            validator: (value) {
              final v = (value ?? '').trim();
              if (v.isEmpty) return 'Username wajib diisi.';
              if (v.length > 30) {
                return 'Username maksimal 30 karakter.';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: passwordController,
            obscureText: obscurePassword,
            textInputAction: TextInputAction.done,
            autocorrect: false,
            enableSuggestions: false,
            autofillHints: const [AutofillHints.password],
            decoration: InputDecoration(
              labelText: 'Password',
              hintText: 'Masukkan password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: obscurePassword
                    ? 'Tampilkan password'
                    : 'Sembunyikan password',
                icon: Icon(
                  obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: onTogglePassword,
              ),
            ),
            onFieldSubmitted: (_) => onSubmit(),
            validator: (value) =>
                (value ?? '').isEmpty ? 'Password wajib diisi.' : null,
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: auth.isSubmitting ? null : onSubmit,
            child: auth.isSubmitting
                ? SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: scheme.onPrimary,
                    ),
                  )
                : const Text('Masuk'),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Hanya untuk siswa, guru, dan wali murid.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: Text(
              '${AppConstants.appName} · ${AppConstants.appTagline}',
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _errorWithFields(String message, Map<String, List<String>> fields) {
    if (fields.isEmpty) return message;
    final buffer = StringBuffer(message);
    for (final entry in fields.entries) {
      buffer.writeln();
      buffer.write('• ${entry.key}: ${entry.value.join(', ')}');
    }
    return buffer.toString();
  }
}

/// Panel brand lebar (tablet/desktop/web) — solid ink, tanpa gradient.
class _LoginAside extends StatelessWidget {
  const _LoginAside();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return ColoredBox(
      color: scheme.inverseSurface,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AuthBrand(onDark: true),
              const Spacer(),
              Text(
                'Satu ruang untuk akademik,\nabsensi, dan keuangan.',
                style: textTheme.displaySmall?.copyWith(
                  color: scheme.onInverseSurface,
                  height: 1.2,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Pantau perkembangan belajar, kehadiran, dan administrasi '
                'sekolah dalam satu aplikasi yang tenang dan terstruktur.',
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onInverseSurface.withValues(alpha: 0.66),
                  height: 1.6,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final label in const ['Siswa', 'Guru', 'Wali Murid'])
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.onInverseSurface.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                        border: Border.all(
                          color: scheme.onInverseSurface.withValues(
                            alpha: 0.14,
                          ),
                        ),
                      ),
                      child: Text(
                        label,
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onInverseSurface.withValues(
                            alpha: 0.86,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
