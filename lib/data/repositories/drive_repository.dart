import 'dart:async';
import 'dart:io';
import '../../core/models/drive_file.dart';
import '../../core/models/drive_folder.dart';
import '../local/drive_database.dart';
import '../tdlib/tdlib_client.dart';
import '../tdlib/telegram_message_mapper.dart';

typedef FileExistsCheck = Future<bool> Function(String path);

class DriveRepository {
  final TdlibClient _tdlib;
  final DriveDatabase _db;
  final FileExistsCheck _fileExists;
  StreamSubscription<Map<String, dynamic>>? _sub;

  DriveRepository({
    required TdlibClient tdlib,
    required DriveDatabase db,
    FileExistsCheck? fileExists,
  })  : _tdlib = tdlib,
        _db = db,
        _fileExists = fileExists ?? ((p) => File(p).exists()) {
    _sub = _tdlib.updates.listen(_handleUpdate);
  }

  void _handleUpdate(Map<String, dynamic> event) {
    final type = event['@type'] as String?;
    if (type == 'updateFile') {
      final file = event['file'] as Map<String, dynamic>?;
      if (file == null) return;
      final id = (file['id'] as num?)?.toInt();
      if (id == null) return;
      final expected = (file['expected_size'] as num?)?.toInt() ?? 0;
      final local = file['local'] as Map<String, dynamic>?;
      final downloaded = (local?['downloaded_size'] as num?)?.toInt() ?? 0;
      final isCompleted = (local?['is_downloading_completed'] as bool?) ?? false;
      final isDownloading = (local?['is_downloading_active'] as bool?) ?? false;
      final path = local?['path'] as String?;

      final status = isCompleted
          ? TransferStatus.completed
          : isDownloading
              ? TransferStatus.downloading
              : TransferStatus.queued;
      final progress = expected > 0 ? (downloaded / expected).clamp(0.0, 1.0) : 0.0;
      _db.updateTransferByTdFileId(id, status, progress, path);
    } else if (type == 'updateNewMessage') {
      final msg = event['message'] as Map<String, dynamic>?;
      if (msg == null || msg['sending_state'] != null) return;
      final mapped = TelegramMessageMapper.mapMessage(msg);
      if (mapped != null) {
        _db.upsertFilesPreservingLocal([mapped]);
      }
    } else if (type == 'updateMessageSendSucceeded') {
      final msg = event['message'] as Map<String, dynamic>?;
      final oldId = (event['old_message_id'] as num?)?.toInt();
      if (msg != null) {
        final chatId = (msg['chat_id'] as num?)?.toInt();
        if (chatId != null && oldId != null) {
          _db.deleteFile(chatId, oldId);
        }
        final mapped = TelegramMessageMapper.mapMessage(msg);
        if (mapped != null) {
          _db.upsertFilesPreservingLocal([mapped]);
        }
      }
    } else if (type == 'updateDeleteMessages') {
      final isPermanent = (event['is_permanent'] as bool?) ?? false;
      final chatId = (event['chat_id'] as num?)?.toInt();
      final ids = event['message_ids'] as List<dynamic>?;
      if (isPermanent && chatId != null && ids != null) {
        for (final rawId in ids) {
          final id = (rawId as num?)?.toInt();
          if (id != null) _db.deleteFile(chatId, id);
        }
      }
    }
  }

  Future<void> syncSavedMessagesAndChannels() async {
    final me = await _tdlib.send({'@type': 'getMe'});
    final myId = (me['id'] as num?)?.toInt();
    if (myId != null) {
      final savedChat = await _tdlib.send({
        '@type': 'createPrivateChat',
        'user_id': myId,
        'force': false,
      });
      final savedChatId = (savedChat['id'] as num?)?.toInt() ?? myId;
      await _db.upsertFolder(
        DriveFolder(
          chatId: savedChatId,
          title: 'Saved Messages',
          isSavedMessages: true,
          updatedAt: DateTime.now(),
        ),
      );
      await _syncChatHistory(savedChatId);
    }

    try {
      await _tdlib.send({
        '@type': 'loadChats',
        'chat_list': {'@type': 'chatListMain'},
        'limit': 100,
      });
    } catch (_) {
      // loadChats mengembalikan 404 saat semua chat sudah termuat.
    }

    final chatsRes = await _tdlib.send({
      '@type': 'getChats',
      'chat_list': {'@type': 'chatListMain'},
      'limit': 100,
    });
    final chatIds = (chatsRes['chat_ids'] as List<dynamic>? ?? [])
        .map((e) => (e as num).toInt())
        .toList();

    for (final chatId in chatIds) {
      final chat = await _tdlib.send({'@type': 'getChat', 'chat_id': chatId});
      final type = chat['type'] as Map<String, dynamic>?;
      if (type?['@type'] == 'chatTypeSupergroup' &&
          (type?['is_channel'] as bool? ?? false)) {
        final title = (chat['title'] as String?) ?? 'Channel $chatId';
        await _db.upsertFolder(
          DriveFolder(
            chatId: chatId,
            title: title,
            isSavedMessages: false,
            updatedAt: DateTime.now(),
          ),
        );
        await _syncChatHistory(chatId);
      }
    }
  }

  Future<void> _syncChatHistory(int chatId) async {
    final res = await _tdlib.send({
      '@type': 'getChatHistory',
      'chat_id': chatId,
      'from_message_id': 0,
      'offset': 0,
      'limit': 50,
      'only_local': false,
    });
    final messages = res['messages'] as List<dynamic>? ?? [];
    final mapped = <DriveFile>[];
    for (final raw in messages) {
      if (raw is Map<String, dynamic>) {
        final file = TelegramMessageMapper.mapMessage(raw);
        if (file != null) mapped.add(file);
      }
    }
    if (mapped.isNotEmpty) {
      await _db.upsertFilesPreservingLocal(mapped);
    }
  }

  Future<List<DriveFile>> search(String query) async {
    final local = await _db.searchLocalFiles(query);
    if (query.trim().isEmpty) return local;
    try {
      final res = await _tdlib.send({
        '@type': 'searchMessages',
        'query': query.trim(),
        'limit': 30,
      });
      final messages = res['messages'] as List<dynamic>? ?? [];
      final remote = <DriveFile>[];
      for (final raw in messages) {
        if (raw is Map<String, dynamic>) {
          final f = TelegramMessageMapper.mapMessage(raw);
          if (f != null) remote.add(f);
        }
      }
      if (remote.isNotEmpty) {
        await _db.upsertFilesPreservingLocal(remote);
        return await _db.searchLocalFiles(query);
      }
    } catch (_) {
      // Fallback to local metadata cache if offline or TDLib not ready.
    }
    return local;
  }

  Future<void> createFolder(String title) async {
    final res = await _tdlib.send({
      '@type': 'createNewSupergroupChat',
      'title': title.trim(),
      'is_channel': true,
      'description': 'Telegram Drive folder',
    });
    final chatId = (res['id'] as num?)?.toInt();
    if (chatId != null) {
      await _db.upsertFolder(
        DriveFolder(
          chatId: chatId,
          title: title.trim(),
          updatedAt: DateTime.now(),
        ),
      );
    }
  }

  Future<void> uploadFile(int chatId, String localPath) async {
    final trimmed = localPath.trim();
    if (trimmed.isEmpty || !await _fileExists(trimmed)) {
      throw Exception('File lokal tidak ditemukan atau tidak bisa dibaca');
    }
    final size = await File(trimmed).length();
    if (size == 0) {
      throw Exception('File kosong (0 byte) tidak bisa diupload');
    }
    try {
      await _tdlib.send({
        '@type': 'sendMessage',
        'chat_id': chatId,
        'input_message_content': {
          '@type': 'inputMessageDocument',
          'document': {
            '@type': 'inputDocument',
            'document': {'@type': 'inputFileLocal', 'path': trimmed},
            'disable_content_type_detection': false,
          },
        },
      });
    } catch (e) {
      throw Exception('$e [path=$trimmed, size=$size]');
    }
    final fileName = trimmed.split(RegExp(r'[/\\]')).last;
    await _db.logActivity(
      ActivityEvent(
        chatId: chatId,
        messageId: 0,
        fileName: fileName,
        action: 'Anda mengupload',
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<void> downloadFile(DriveFile file) async {
    var tdFileId = file.tdFileId;
    if (file.messageId > 0) {
      try {
        final msg = await _tdlib.send({
          '@type': 'getMessage',
          'chat_id': file.chatId,
          'message_id': file.messageId,
        });
        final fresh = TelegramMessageMapper.mapMessage(msg);
        if (fresh != null && fresh.tdFileId > 0) {
          tdFileId = fresh.tdFileId;
          await _db.upsertFilesPreservingLocal([fresh]);
        }
      } catch (_) {}
    }

    await _db.updateLocalPath(
      file.chatId,
      file.messageId,
      file.localPath,
      TransferStatus.downloading,
      progress: 0.0,
    );
    final res = await _tdlib.send({
      '@type': 'downloadFile',
      'file_id': tdFileId,
      'priority': 32,
      'offset': 0,
      'limit': 0,
      'synchronous': false,
    });
    final local = res['local'] as Map<String, dynamic>?;
    final isCompleted = (local?['is_downloading_completed'] as bool?) ?? false;
    final path = local?['path'] as String?;
    if (isCompleted && path != null && path.isNotEmpty && await _fileExists(path)) {
      await _db.updateLocalPath(
        file.chatId,
        file.messageId,
        path,
        TransferStatus.completed,
        progress: 1.0,
      );
    }
    await _db.logActivity(
      ActivityEvent(
        chatId: file.chatId,
        messageId: file.messageId,
        fileName: file.displayName,
        action: 'You downloaded',
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<String> ensureLocalFile(
    DriveFile file, {
    Duration timeout = const Duration(minutes: 5),
  }) async {
    final existing = file.localPath;
    if (existing != null && existing.isNotEmpty && await _fileExists(existing)) {
      final f = File(existing);
      if (await f.length() > 0) return existing;
    }
    await downloadFile(file);
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      final updated = await getFileRecord(file.chatId, file.messageId);
      final path = updated?.localPath;
      if (updated != null &&
          updated.transferStatus == TransferStatus.completed &&
          path != null &&
          path.isNotEmpty &&
          await _fileExists(path)) {
        return path;
      }
      if (updated?.transferStatus == TransferStatus.failed) {
        throw Exception('Gagal mengunduh file dari Telegram');
      }
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    throw Exception('Waktu tunggu unduhan habis');
  }

  Future<void> removeOffline(DriveFile file) async {
    final path = file.localPath;
    if (path != null && path.isNotEmpty) {
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    }
    if (file.tdFileId > 0) {
      try {
        await _tdlib.send({
          '@type': 'deleteFile',
          'file_id': file.tdFileId,
        });
      } catch (_) {}
    }
    await _db.updateLocalPath(
      file.chatId,
      file.messageId,
      null,
      TransferStatus.none,
      progress: 0.0,
    );
    await _db.logActivity(
      ActivityEvent(
        chatId: file.chatId,
        messageId: file.messageId,
        fileName: file.displayName,
        action: 'You removed offline',
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<void> toggleStar(DriveFile file) async {
    final next = !file.isStarred;
    await _db.setStarred(file.chatId, file.messageId, next);
    await _db.logActivity(
      ActivityEvent(
        chatId: file.chatId,
        messageId: file.messageId,
        fileName: file.displayName,
        action: next ? 'You starred' : 'You unstarred',
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<void> renameFile(DriveFile file, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    await _db.renameLocal(file.chatId, file.messageId, trimmed);
    await _db.logActivity(
      ActivityEvent(
        chatId: file.chatId,
        messageId: file.messageId,
        fileName: trimmed,
        action: 'You renamed',
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<void> moveFile(DriveFile file, int targetChatId) async {
    if (file.chatId == targetChatId) return;
    await _tdlib.send({
      '@type': 'forwardMessages',
      'chat_id': targetChatId,
      'from_chat_id': file.chatId,
      'message_ids': [file.messageId],
      'send_copy': true,
      'remove_caption': false,
    });
    await _tdlib.send({
      '@type': 'deleteMessages',
      'chat_id': file.chatId,
      'message_ids': [file.messageId],
      'revoke': true,
    });
    await _db.deleteFile(file.chatId, file.messageId);
    await _db.logActivity(
      ActivityEvent(
        chatId: targetChatId,
        messageId: 0,
        fileName: file.displayName,
        action: 'Anda memindahkan',
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<void> deleteFile(DriveFile file) async {
    await _db.deleteFile(file.chatId, file.messageId);
    await _tdlib.send({
      '@type': 'deleteMessages',
      'chat_id': file.chatId,
      'message_ids': [file.messageId],
      'revoke': true,
    });
    await _db.logActivity(
      ActivityEvent(
        chatId: file.chatId,
        messageId: file.messageId,
        fileName: file.displayName,
        action: 'You deleted',
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<List<DriveFile>> verifyOfflineFiles() async {
    final files = await _db.getOfflineFiles();
    final valid = <DriveFile>[];
    for (final file in files) {
      if (file.transferStatus == TransferStatus.completed) {
        final path = file.localPath;
        if (path == null || !await _fileExists(path)) {
          await _db.updateLocalPath(
            file.chatId,
            file.messageId,
            null,
            TransferStatus.none,
          );
          continue;
        }
      }
      valid.add(file);
    }
    return valid;
  }

  Future<DriveFile?> getFileRecord(int chatId, int messageId) async {
    final files = await _db.getFilesInFolder(chatId);
    for (final f in files) {
      if (f.messageId == messageId) return f;
    }
    return null;
  }

  Future<void> clearLocalCache() async {
    final offline = await _db.getOfflineFiles();
    for (final f in offline) {
      final path = f.localPath;
      if (path != null && path.isNotEmpty) {
        final file = File(path);
        if (await file.exists()) {
          try {
            await file.delete();
          } catch (_) {}
        }
      }
      await _db.updateLocalPath(
        f.chatId,
        f.messageId,
        null,
        TransferStatus.none,
      );
    }
  }

  Future<void> dispose() async {
    await _sub?.cancel();
  }
}
