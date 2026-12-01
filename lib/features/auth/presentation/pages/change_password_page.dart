import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../application/auth_controller.dart';

/// Halaman wajib ganti password.
///
/// Setelah password berhasil diubah, backend mencabut SEMUA token
/// (termasuk token perangkat ini), sehingga aplikasi mengarahkan pengguna
/// ke halaman login dengan pemberitahuan.
class ChangePasswordPage extends ConsumerStatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  ConsumerState<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends ConsumerState<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await ref
        .read(authStateProvider.notifier)
        .changePassword(
          currentPassword: _currentController.text,
          newPassword: _newController.text,
          confirmation: _confirmController.text,
        );
    // Redirect ke /login ditangani router (sesi lokal dibersihkan di controller).
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Ganti Password')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.formMaxWidth,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusLg,
                          ),
                        ),
                        child: Icon(
                          Icons.lock_reset_rounded,
                          size: 28,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Anda Wajib Mengganti Password',
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge?.copyWith(
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Demi keamanan akun Anda, buat password baru sebelum '
                      'menggunakan aplikasi. Setelah berhasil, Anda perlu '
                      'login kembali.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (auth.errorMessage != null) ...[
                      AppBanner(
                        message: _withFieldErrors(
                          auth.errorMessage!,
                          auth.fieldErrors,
                        ),
                        tone: BannerTone.error,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    _PasswordField(
                      controller: _currentController,
                      label: 'Password saat ini',
                      icon: Icons.lock_outline_rounded,
                      obscure: _obscureCurrent,
                      textInputAction: TextInputAction.next,
                      onToggleObscure: () =>
                          setState(() => _obscureCurrent = !_obscureCurrent),
                      validator: (v) => (v ?? '').isEmpty
                          ? 'Password saat ini wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _PasswordField(
                      controller: _newController,
                      label: 'Password baru (min. 8 karakter)',
                      icon: Icons.lock_rounded,
                      obscure: _obscureNew,
                      textInputAction: TextInputAction.next,
                      onToggleObscure: () =>
                          setState(() => _obscureNew = !_obscureNew),
                      validator: (v) {
                        final value = v ?? '';
                        if (value.isEmpty) return 'Password baru wajib diisi.';
                        if (value.length < 8) {
                          return 'Password baru minimal 8 karakter.';
                        }
                        if (value == _currentController.text) {
                          return 'Password baru tidak boleh sama dengan password lama.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _PasswordField(
                      controller: _confirmController,
                      label: 'Konfirmasi password baru',
                      icon: Icons.verified_user_outlined,
                      obscure: _obscureConfirm,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      onToggleObscure: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                      validator: (v) {
                        if ((v ?? '').isEmpty) {
                          return 'Konfirmasi password wajib diisi.';
                        }
                        if (v != _newController.text) {
                          return 'Konfirmasi password tidak cocok.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton(
                      onPressed: auth.isSubmitting ? null : _submit,
                      child: auth.isSubmitting
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: scheme.onPrimary,
                              ),
                            )
                          : const Text('Simpan Password Baru'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _withFieldErrors(String message, Map<String, List<String>> fields) {
    if (fields.isEmpty) return message;
    final buffer = StringBuffer(message);
    for (final entry in fields.entries) {
      buffer.writeln();
      buffer.write('• ${entry.key}: ${entry.value.join(', ')}');
    }
    return buffer.toString();
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    required this.icon,
    required this.obscure,
    required this.onToggleObscure,
    required this.validator,
    this.textInputAction,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool obscure;
  final VoidCallback onToggleObscure;
  final String? Function(String?) validator;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      textInputAction: textInputAction,
      autocorrect: false,
      enableSuggestions: false,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          tooltip: obscure ? 'Tampilkan password' : 'Sembunyikan password',
          onPressed: onToggleObscure,
        ),
      ),
      onFieldSubmitted: onSubmitted,
      validator: validator,
    );
  }
}
