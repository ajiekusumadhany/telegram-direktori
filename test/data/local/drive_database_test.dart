import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:telegram_drive/core/models/drive_file.dart';
import 'package:telegram_drive/data/local/drive_database.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('upsertFilesPreservingLocal keeps isStarred, customTitle, and localPath on re-sync', () async {
    final db = await DriveDatabase.open(path: inMemoryDatabasePath, inMemory: true);
    final initial = DriveFile(
      chatId: 100,
      messageId: 1,
      tdFileId: 50,
      name: 'Q4 Proposal.pdf',
      mimeType: 'application/pdf',
      type: DriveFileType.pdf,
      sizeBytes: 1024,
      createdAt: DateTime(2026, 10, 31),
    );
    await db.upsertFilesPreservingLocal([initial]);
    await db.setStarred(100, 1, true);
    await db.renameLocal(100, 1, 'Q4 Final.pdf');
    await db.updateLocalPath(100, 1, '/tmp/q4.pdf', TransferStatus.completed);

    await db.upsertFilesPreservingLocal([initial.copyWith(tdFileId: 99)]);

    final rows = await db.getFilesInFolder(100);
    expect(rows, hasLength(1));
    expect(rows.first.tdFileId, 99);
    expect(rows.first.isStarred, isTrue);
    expect(rows.first.customTitle, 'Q4 Final.pdf');
    expect(rows.first.localPath, '/tmp/q4.pdf');
    await db.close();
  });
}
