import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/drive_theme.dart';
import '../../data/repositories/auth_repository.dart';

class AuthScreen extends ConsumerStatefulWidget {
  final AuthStep? testStep;
  final Future<void> Function(int apiId, String apiHash)? onSubmitCredentials;
  final Future<void> Function(String phone)? onSubmitPhone;
  final Future<void> Function(String code)? onSubmitCode;
  final Future<void> Function(String password)? onSubmitPassword;
  final Future<void> Function()? onResetCredentials;

  const AuthScreen({
    super.key,
    this.testStep,
    this.onSubmitCredentials,
    this.onSubmitPhone,
    this.onSubmitCode,
    this.onSubmitPassword,
    this.onResetCredentials,
  });

  factory AuthScreen.forTest({AuthStep step = AuthStep.needsApiCredentials}) =>
      AuthScreen(testStep: step);

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _apiIdController = TextEditingController();
  final _apiHashController = TextEditingController();
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _apiIdError;
  String? _apiHashError;
  String? _inputError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _apiIdController.dispose();
    _apiHashController.dispose();
    _phoneController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitCredentials() async {
    final parsedId = int.tryParse(_apiIdController.text.trim());
    final hash = _apiHashController.text.trim();

    setState(() {
      _apiIdError = parsedId == null ? 'API ID harus berupa angka' : null;
      _apiHashError = hash.isEmpty ? 'API Hash wajib diisi' : null;
      _inputError = null;
    });

    if (_apiIdError != null || _apiHashError != null) return;

    setState(() => _isSubmitting = true);
    try {
      await widget.onSubmitCredentials?.call(parsedId!, hash);
    } catch (e) {
      if (mounted) setState(() => _inputError = e.toString());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _submitSingleField(
    String value,
    String emptyMessage,
    Future<void> Function(String)? callback,
  ) async {
    if (value.trim().isEmpty) {
      setState(() => _inputError = emptyMessage);
      return;
    }
    setState(() {
      _inputError = null;
      _isSubmitting = true;
    });
    try {
      await callback?.call(value.trim());
    } catch (e) {
      if (mounted) setState(() => _inputError = e.toString());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.testStep ?? ref.watch(authStepProvider);

    return Scaffold(
      backgroundColor: DriveTheme.surfaceWhite,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.asset(
                        'assets/images/logo.png',
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Telegram Direktori',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: DriveTheme.textPrimary,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Hubungkan langsung ke akun Telegram Anda sendiri. Tanpa server pusat.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: DriveTheme.textSecondary,
                        ),
                  ),
                  const SizedBox(height: 28),
                  if (_inputError != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: DriveTheme.pdfRed.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _inputError!,
                        style: const TextStyle(color: DriveTheme.pdfRed),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (step == AuthStep.needsApiCredentials) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: DriveTheme.searchPillColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cara cepat dapat API ID & API Hash (gratis, 1 menit):',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: DriveTheme.textPrimary,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            '1. Buka my.telegram.org & masuk dengan nomor Telegram Anda.\n'
                            '2. Pilih "API development tools" lalu buat aplikasi baru.\n'
                            '3. Salin App api_id & App api_hash ke kolom di bawah.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                              color: DriveTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      key: const Key('api_id_field'),
                      controller: _apiIdController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'API ID',
                        errorText: _apiIdError,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      key: const Key('api_hash_field'),
                      controller: _apiHashController,
                      decoration: InputDecoration(
                        labelText: 'API Hash',
                        errorText: _apiHashError,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      key: const Key('submit_creds_button'),
                      onPressed: _isSubmitting ? null : _submitCredentials,
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Lanjutkan'),
                    ),
                  ] else if (step == AuthStep.needsPhone) ...[
                    TextField(
                      key: const Key('phone_field'),
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Nomor HP (dengan kode negara, misal +62...)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => _submitSingleField(
                                _phoneController.text,
                                'Nomor HP wajib diisi',
                                widget.onSubmitPhone,
                              ),
                      child: const Text('Kirim Kode OTP'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _isSubmitting
                          ? null
                          : () async {
                              setState(() {
                                _inputError = null;
                                _isSubmitting = true;
                              });
                              try {
                                await widget.onResetCredentials?.call();
                              } finally {
                                if (mounted) {
                                  setState(() => _isSubmitting = false);
                                }
                              }
                            },
                      child: const Text('Ganti API ID / API Hash'),
                    ),
                  ] else if (step == AuthStep.needsCode) ...[
                    TextField(
                      key: const Key('code_field'),
                      controller: _codeController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Kode OTP Telegram',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => _submitSingleField(
                                _codeController.text,
                                'Kode OTP wajib diisi',
                                widget.onSubmitCode,
                              ),
                      child: const Text('Verifikasi Kode'),
                    ),
                  ] else if (step == AuthStep.needsPassword) ...[
                    TextField(
                      key: const Key('password_field'),
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Kata Sandi 2FA Telegram',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => _submitSingleField(
                                _passwordController.text,
                                'Kata sandi 2FA wajib diisi',
                                widget.onSubmitPassword,
                              ),
                      child: const Text('Buka Drive'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
