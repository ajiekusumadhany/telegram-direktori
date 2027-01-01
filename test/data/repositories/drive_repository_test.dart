import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:telegram_drive/core/models/drive_file.dart';
import 'package:telegram_drive/data/local/drive_database.dart';
import 'package:telegram_drive/data/repositories/drive_repository.dart';
import 'package:telegram_drive/data/tdlib/tdlib_client.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('verifyOfflineFiles marks missing disk file as TransferStatus.none', () async {
    final db = await DriveDatabase.open(
      path: inMemoryDatabasePath,
      inMemory: true,
    );
    final repo = DriveRepository(
      tdlib: FakeTdlibClient(),
      db: db,
      fileExists: (_) async => false,
    );
    await db.upsertFilesPreservingLocal([
      DriveFile(
        chatId: 1,
        messageId: 10,
        tdFileId: 5,
        name: 'missing.pdf',
        type: DriveFileType.pdf,
        sizeBytes: 100,
        createdAt: DateTime(2026, 11, 1),
        localPath: '/nonexistent/missing.pdf',
        transferStatus: TransferStatus.completed,
      ),
    ]);

    final offline = await repo.verifyOfflineFiles();
    expect(offline, isEmpty);
    final all = await db.getFilesInFolder(1);
    expect(all.first.localPath, isNull);
    expect(all.first.transferStatus, TransferStatus.none);
    await repo.dispose();
    await db.close();
  });
}
