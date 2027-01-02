import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/providers/app_providers.dart';
import 'core/theme/drive_theme.dart';
import 'data/repositories/auth_repository.dart';
import 'features/auth/auth_screen.dart';
import 'features/shell/drive_shell.dart';

class TelegramDriveApp extends ConsumerWidget {
  final AuthStep? initialAuthStep;

  const TelegramDriveApp({super.key, this.initialAuthStep});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Telegram Direktori',
      debugShowCheckedModeBanner: false,
      theme: DriveTheme.light(),
      home: _buildHome(ref),
    );
  }

  Widget _buildHome(WidgetRef ref) {
    if (initialAuthStep != null) {
      return initialAuthStep == AuthStep.ready
          ? const DriveShell()
          : AuthScreen(testStep: initialAuthStep);
    }

    final backendAsync = ref.watch(appBackendProvider);
    final authStepAsync = ref.watch(authStepStreamProvider);

    return backendAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Gagal memulai aplikasi:\n$err',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
      data: (backend) {
        final step =
            authStepAsync.valueOrNull ?? backend.authRepository.currentStep;
        if (step == AuthStep.ready) {
          return DriveShell(backend: backend);
        }
        return AuthScreen(
          testStep: step,
          onSubmitCredentials: backend.authRepository.submitApiCredentials,
          onSubmitPhone: backend.authRepository.submitPhone,
          onSubmitCode: backend.authRepository.submitCode,
          onSubmitPassword: backend.authRepository.submitPassword,
          onResetCredentials: backend.authRepository.logout,
        );
      },
    );
  }
}
