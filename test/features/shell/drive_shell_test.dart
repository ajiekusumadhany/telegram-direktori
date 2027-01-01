import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_drive/core/theme/drive_theme.dart';
import 'package:telegram_drive/features/shell/drive_shell.dart';

void main() {
  testWidgets('renders Search in Drive pill, 4 bottom tabs, and Camera + New FABs', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: DriveTheme.light(),
        home: DriveShell.forTest(),
      ),
    );

    expect(find.text('Search in Drive'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Starred'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Files'), findsOneWidget);
    expect(find.text('New'), findsOneWidget);
    expect(find.byIcon(Icons.photo_camera_outlined), findsOneWidget);
  });
}
