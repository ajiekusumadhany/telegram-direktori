import '../../core/models/drive_file.dart';

class TelegramMessageMapper {
  static const _supportedContentTypes = {
    'messageDocument',
    'messagePhoto',
    'messageVideo',
    'messageAudio',
  };

  static DriveFile? mapMessage(Map<String, dynamic> tdMessage) {
    final content = tdMessage['content'] as Map<String, dynamic>?;
    if (content == null) return null;

    final contentType = content['@type'] as String?;
    if (contentType == null || !_supportedContentTypes.contains(contentType)) {
      return null;
    }

    final chatId = (tdMessage['chat_id'] as num?)?.toInt();
    final messageId = (tdMessage['id'] as num?)?.toInt();
    final dateSec = (tdMessage['date'] as num?)?.toInt() ?? 0;
    if (chatId == null || messageId == null) return null;

    final createdAt = DateTime.fromMillisecondsSinceEpoch(dateSec * 1000);

    switch (contentType) {
      case 'messageDocument':
        final doc = content['document'] as Map<String, dynamic>?;
        final file = doc?['document'] as Map<String, dynamic>?;
        if (doc == null || file == null) return null;
        final name = (doc['file_name'] as String?)?.trim();
        final fileName = (name == null || name.isEmpty) ? 'Document_$messageId' : name;
        final mime = doc['mime_type'] as String?;
        return _buildFile(
          chatId: chatId,
          messageId: messageId,
          fileMap: file,
          name: fileName,
          mimeType: mime,
          type: DriveFileType.fromMimeAndName(mime, fileName),
          createdAt: createdAt,
        );

      case 'messagePhoto':
        final photo = content['photo'] as Map<String, dynamic>?;
        final sizes = photo?['sizes'] as List<dynamic>?;
        if (sizes == null || sizes.isEmpty) return null;
        final largest = sizes.last as Map<String, dynamic>;
        final file = largest['photo'] as Map<String, dynamic>?;
        if (file == null) return null;
        final fileName = 'Photo_$messageId.jpg';
        return _buildFile(
          chatId: chatId,
          messageId: messageId,
          fileMap: file,
          name: fileName,
          mimeType: 'image/jpeg',
          type: DriveFileType.image,
          createdAt: createdAt,
        );

      case 'messageVideo':
        final video = content['video'] as Map<String, dynamic>?;
        final file = video?['video'] as Map<String, dynamic>?;
        if (video == null || file == null) return null;
        final rawName = (video['file_name'] as String?)?.trim();
        final fileName =
            (rawName == null || rawName.isEmpty) ? 'Video_$messageId.mp4' : rawName;
        return _buildFile(
          chatId: chatId,
          messageId: messageId,
          fileMap: file,
          name: fileName,
          mimeType: video['mime_type'] as String? ?? 'video/mp4',
          type: DriveFileType.video,
          createdAt: createdAt,
        );

      case 'messageAudio':
        final audio = content['audio'] as Map<String, dynamic>?;
        final file = audio?['audio'] as Map<String, dynamic>?;
        if (audio == null || file == null) return null;
        final rawName = (audio['file_name'] as String?)?.trim();
        final fileName =
            (rawName == null || rawName.isEmpty) ? 'Audio_$messageId.mp3' : rawName;
        return _buildFile(
          chatId: chatId,
          messageId: messageId,
          fileMap: file,
          name: fileName,
          mimeType: audio['mime_type'] as String? ?? 'audio/mpeg',
          type: DriveFileType.audio,
          createdAt: createdAt,
        );
    }
    return null;
  }

  static DriveFile _buildFile({
    required int chatId,
    required int messageId,
    required Map<String, dynamic> fileMap,
    required String name,
    required String? mimeType,
    required DriveFileType type,
    required DateTime createdAt,
  }) {
    final tdFileId = (fileMap['id'] as num?)?.toInt() ?? 0;
    final sizeBytes = (fileMap['size'] as num?)?.toInt() ?? 0;
    final local = fileMap['local'] as Map<String, dynamic>?;
    final isCompleted = (local?['is_downloading_completed'] as bool?) ?? false;
    final path = local?['path'] as String?;

    return DriveFile(
      chatId: chatId,
      messageId: messageId,
      tdFileId: tdFileId,
      name: name,
      mimeType: mimeType,
      type: type,
      sizeBytes: sizeBytes,
      createdAt: createdAt,
      localPath: (isCompleted && path != null && path.isNotEmpty) ? path : null,
      transferStatus:
          (isCompleted && path != null && path.isNotEmpty)
              ? TransferStatus.completed
              : TransferStatus.none,
      transferProgress: isCompleted ? 1.0 : 0.0,
    );
  }
}
