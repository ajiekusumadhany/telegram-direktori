import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_drive/core/theme/drive_theme.dart';

void main() {
  test('DriveTheme.light uses Material 3 and Drive palette tokens', () {
    final theme = DriveTheme.light();
    expect(theme.useMaterial3, isTrue);
    expect(theme.colorScheme.surface, const Color(0xFFFFFFFF));
    expect(DriveTheme.cameraFabColor, const Color(0xFFA8DAB5));
    expect(DriveTheme.searchPillColor, const Color(0xFFEFF3F8));
    expect(DriveTheme.navIndicatorColor, const Color(0xFFC2E7FF));
  });
}
