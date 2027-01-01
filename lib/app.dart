import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/drive_theme.dart';
import 'features/auth/auth_screen.dart';
import 'features/shell/drive_shell.dart';
import 'data/repositories/auth_repository.dart';

class TelegramDriveApp extends ConsumerWidget {
  final AuthStep? initialAuthStep;

  const TelegramDriveApp({super.key, this.initialAuthStep});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authStep = initialAuthStep ?? ref.watch(authStepProvider);
    return MaterialApp(
      title: 'Telegram Drive',
      debugShowCheckedModeBanner: false,
      theme: DriveTheme.light(),
      home: authStep == AuthStep.ready
          ? const DriveShell()
          : const AuthScreen(),
    );
  }
}
