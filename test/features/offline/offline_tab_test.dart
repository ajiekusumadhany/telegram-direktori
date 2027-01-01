import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_drive/core/models/drive_file.dart';
import 'package:telegram_drive/features/offline/offline_tab.dart';

void main() {
  testWidgets('OfflineTab shows empty state and retry button for failed transfers', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: OfflineTab.forTest(files: []))),
    );
    expect(find.text('Belum ada file offline'), findsOneWidget);

    final failed = DriveFile(
      chatId: 1,
      messageId: 2,
      tdFileId: 9,
      name: 'Report.pdf',
      type: DriveFileType.pdf,
      sizeBytes: 500,
      createdAt: DateTime(2026, 11, 1),
      transferStatus: TransferStatus.failed,
    );
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: OfflineTab.forTest(files: [failed]))),
    );
    expect(find.text('Report.pdf'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });
}
