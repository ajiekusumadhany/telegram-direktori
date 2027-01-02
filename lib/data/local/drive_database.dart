import 'package:sqflite/sqflite.dart';
import '../../core/models/drive_file.dart';
import '../../core/models/drive_folder.dart';

class DriveDatabase {
  final Database _db;

  DriveDatabase._(this._db);

  static Future<DriveDatabase> open({
    required String path,
    bool inMemory = false,
  }) async {
    final db = await databaseFactory.openDatabase(
      inMemory ? inMemoryDatabasePath : path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE folders (
              chat_id INTEGER PRIMARY KEY,
              title TEXT NOT NULL,
              is_saved_messages INTEGER NOT NULL DEFAULT 0,
              item_count INTEGER NOT NULL DEFAULT 0,
              updated_at INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE files (
              chat_id INTEGER NOT NULL,
              message_id INTEGER NOT NULL,
              td_file_id INTEGER NOT NULL,
              name TEXT NOT NULL,
              custom_title TEXT,
              mime_type TEXT,
              type TEXT NOT NULL,
              size_bytes INTEGER NOT NULL,
              created_at INTEGER NOT NULL,
              last_opened_at INTEGER,
              is_starred INTEGER NOT NULL DEFAULT 0,
              local_path TEXT,
              transfer_status TEXT NOT NULL DEFAULT 'none',
              transfer_progress REAL NOT NULL DEFAULT 0.0,
              PRIMARY KEY (chat_id, message_id)
            )
          ''');
          await db.execute('''
            CREATE TABLE activity (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              chat_id INTEGER NOT NULL,
              message_id INTEGER NOT NULL,
              file_name TEXT NOT NULL,
              action TEXT NOT NULL,
              timestamp INTEGER NOT NULL
            )
          ''');
        },
      ),
    );
    return DriveDatabase._(db);
  }

  Future<void> close() => _db.close();

  Future<void> upsertFolder(DriveFolder folder) async {
    await _db.insert(
      'folders',
      {
        'chat_id': folder.chatId,
        'title': folder.title,
        'is_saved_messages': folder.isSavedMessages ? 1 : 0,
        'item_count': folder.itemCount,
        'updated_at': folder.updatedAt.millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<DriveFolder>> getFolders() async {
    final rows = await _db.query(
      'folders',
      orderBy: 'is_saved_messages DESC, updated_at DESC',
    );
    return rows.map(_folderFromMap).toList();
  }

  Future<void> upsertFilesPreservingLocal(List<DriveFile> files) async {
    await _db.transaction((txn) async {
      for (final file in files) {
        final existing = await txn.query(
          'files',
          columns: [
            'is_starred',
            'custom_title',
            'local_path',
            'last_opened_at',
            'transfer_status',
            'transfer_progress',
          ],
          where: 'chat_id = ? AND message_id = ?',
          whereArgs: [file.chatId, file.messageId],
          limit: 1,
        );

        final preserved = existing.isNotEmpty ? existing.first : null;
        final isStarred = preserved != null
            ? (preserved['is_starred'] as int) == 1
            : file.isStarred;
        final customTitle =
            preserved != null ? preserved['custom_title'] as String? : file.customTitle;
        final localPath =
            preserved != null ? preserved['local_path'] as String? : file.localPath;
        final lastOpenedAt = preserved != null
            ? preserved['last_opened_at'] as int?
            : file.lastOpenedAt?.millisecondsSinceEpoch;
        final transferStatus = preserved != null
            ? preserved['transfer_status'] as String
            : file.transferStatus.name;
        final transferProgress = preserved != null
            ? (preserved['transfer_progress'] as num).toDouble()
            : file.transferProgress;

        await txn.insert(
          'files',
          {
            'chat_id': file.chatId,
            'message_id': file.messageId,
            'td_file_id': file.tdFileId,
            'name': file.name,
            'custom_title': customTitle,
            'mime_type': file.mimeType,
            'type': file.type.name,
            'size_bytes': file.sizeBytes,
            'created_at': file.createdAt.millisecondsSinceEpoch,
            'last_opened_at': lastOpenedAt,
            'is_starred': isStarred ? 1 : 0,
            'local_path': localPath,
            'transfer_status': transferStatus,
            'transfer_progress': transferProgress,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<DriveFile>> getFilesInFolder(int chatId) async {
    final rows = await _db.query(
      'files',
      where: 'chat_id = ?',
      whereArgs: [chatId],
      orderBy: 'created_at DESC',
    );
    return rows.map(_fileFromMap).toList();
  }

  Future<List<DriveFile>> getSuggestedFiles({int limit = 30}) async {
    final rows = await _db.query(
      'files',
      orderBy: 'COALESCE(last_opened_at, created_at) DESC',
      limit: limit,
    );
    return rows.map(_fileFromMap).toList();
  }

  Future<List<DriveFile>> getStarredFiles() async {
    final rows = await _db.query(
      'files',
      where: 'is_starred = 1',
      orderBy: 'created_at DESC',
    );
    return rows.map(_fileFromMap).toList();
  }

  Future<List<DriveFile>> getOfflineFiles() async {
    final rows = await _db.query(
      'files',
      where: "transfer_status != 'none'",
      orderBy: 'created_at DESC',
    );
    return rows.map(_fileFromMap).toList();
  }

  Future<List<DriveFile>> searchLocalFiles(String query) async {
    final pattern = '%${query.trim()}%';
    final rows = await _db.query(
      'files',
      where: 'name LIKE ? OR custom_title LIKE ?',
      whereArgs: [pattern, pattern],
      orderBy: 'created_at DESC',
    );
    return rows.map(_fileFromMap).toList();
  }

  Future<void> setStarred(int chatId, int messageId, bool starred) async {
    await _db.update(
      'files',
      {'is_starred': starred ? 1 : 0},
      where: 'chat_id = ? AND message_id = ?',
      whereArgs: [chatId, messageId],
    );
  }

  Future<void> renameLocal(int chatId, int messageId, String newTitle) async {
    await _db.update(
      'files',
      {'custom_title': newTitle},
      where: 'chat_id = ? AND message_id = ?',
      whereArgs: [chatId, messageId],
    );
  }

  Future<void> markOpened(int chatId, int messageId, DateTime openedAt) async {
    await _db.update(
      'files',
      {'last_opened_at': openedAt.millisecondsSinceEpoch},
      where: 'chat_id = ? AND message_id = ?',
      whereArgs: [chatId, messageId],
    );
  }

  Future<void> updateLocalPath(
    int chatId,
    int messageId,
    String? localPath,
    TransferStatus status, {
    double progress = 1.0,
  }) async {
    await _db.update(
      'files',
      {
        'local_path': localPath,
        'transfer_status': status.name,
        'transfer_progress': status == TransferStatus.none ? 0.0 : progress,
      },
      where: 'chat_id = ? AND message_id = ?',
      whereArgs: [chatId, messageId],
    );
  }

  Future<void> updateTransferByTdFileId(
    int tdFileId,
    TransferStatus status,
    double progress,
    String? localPath,
  ) async {
    await _db.update(
      'files',
      {
        'transfer_status': status.name,
        'transfer_progress': progress,
        if (localPath != null && localPath.isNotEmpty) 'local_path': localPath,
      },
      where: 'td_file_id = ?',
      whereArgs: [tdFileId],
    );
  }

  Future<void> deleteFile(int chatId, int messageId) async {
    await _db.delete(
      'files',
      where: 'chat_id = ? AND message_id = ?',
      whereArgs: [chatId, messageId],
    );
  }

  Future<void> clearAllData() async {
    await _db.transaction((txn) async {
      await txn.delete('files');
      await txn.delete('folders');
      await txn.delete('activity');
    });
  }

  Future<void> logActivity(ActivityEvent event) async {
    await _db.insert('activity', {
      'chat_id': event.chatId,
      'message_id': event.messageId,
      'file_name': event.fileName,
      'action': event.action,
      'timestamp': event.timestamp.millisecondsSinceEpoch,
    });
  }

  Future<List<ActivityEvent>> getRecentActivity({int limit = 50}) async {
    final rows = await _db.query(
      'activity',
      orderBy: 'timestamp DESC',
      limit: limit,
    );
    return rows
        .map(
          (r) => ActivityEvent(
            id: r['id'] as int?,
            chatId: r['chat_id'] as int,
            messageId: r['message_id'] as int,
            fileName: r['file_name'] as String,
            action: r['action'] as String,
            timestamp:
                DateTime.fromMillisecondsSinceEpoch(r['timestamp'] as int),
          ),
        )
        .toList();
  }

  DriveFolder _folderFromMap(Map<String, Object?> r) {
    return DriveFolder(
      chatId: r['chat_id'] as int,
      title: r['title'] as String,
      isSavedMessages: (r['is_saved_messages'] as int) == 1,
      itemCount: r['item_count'] as int,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(r['updated_at'] as int),
    );
  }

  DriveFile _fileFromMap(Map<String, Object?> r) {
    final typeName = r['type'] as String;
    final statusName = r['transfer_status'] as String;
    final lastOpenedMs = r['last_opened_at'] as int?;
    return DriveFile(
      chatId: r['chat_id'] as int,
      messageId: r['message_id'] as int,
      tdFileId: r['td_file_id'] as int,
      name: r['name'] as String,
      customTitle: r['custom_title'] as String?,
      mimeType: r['mime_type'] as String?,
      type: DriveFileType.values.firstWhere(
        (e) => e.name == typeName,
        orElse: () => DriveFileType.other,
      ),
      sizeBytes: r['size_bytes'] as int,
      createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
      lastOpenedAt: lastOpenedMs != null
          ? DateTime.fromMillisecondsSinceEpoch(lastOpenedMs)
          : null,
      isStarred: (r['is_starred'] as int) == 1,
      localPath: r['local_path'] as String?,
      transferStatus: TransferStatus.values.firstWhere(
        (e) => e.name == statusName,
        orElse: () => TransferStatus.none,
      ),
      transferProgress: (r['transfer_progress'] as num).toDouble(),
    );
  }
}
