import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_drive/core/theme/drive_theme.dart';
import 'package:telegram_drive/features/shell/drive_shell.dart';

void main() {
  testWidgets('renders Cari di Drive pill, 4 bottom tabs, and Camera + Baru FABs', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: DriveTheme.light(),
        home: DriveShell.forTest(),
      ),
    );

    expect(find.text('Cari di Drive'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Berbintang'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('File'), findsOneWidget);
    expect(find.text('Baru'), findsOneWidget);
    expect(find.byIcon(Icons.photo_camera_outlined), findsOneWidget);
  });
}
