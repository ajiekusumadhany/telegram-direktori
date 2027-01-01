enum DriveFileType {
  doc,
  slide,
  sheet,
  pdf,
  image,
  video,
  audio,
  other;

  static DriveFileType fromMimeAndName(String? mimeType, String name) {
    final mime = (mimeType ?? '').toLowerCase();
    final lower = name.toLowerCase();

    if (mime == 'application/pdf' || lower.endsWith('.pdf')) {
      return DriveFileType.pdf;
    }
    if (mime.contains('spreadsheet') ||
        mime.contains('excel') ||
        lower.endsWith('.xlsx') ||
        lower.endsWith('.xls') ||
        lower.endsWith('.csv')) {
      return DriveFileType.sheet;
    }
    if (mime.contains('presentation') ||
        mime.contains('powerpoint') ||
        lower.endsWith('.pptx') ||
        lower.endsWith('.ppt')) {
      return DriveFileType.slide;
    }
    if (mime.contains('wordprocessing') ||
        mime.contains('msword') ||
        mime == 'text/plain' ||
        lower.endsWith('.docx') ||
        lower.endsWith('.doc') ||
        lower.endsWith('.txt') ||
        lower.endsWith('.md')) {
      return DriveFileType.doc;
    }
    if (mime.startsWith('image/') ||
        lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp')) {
      return DriveFileType.image;
    }
    if (mime.startsWith('video/') ||
        lower.endsWith('.mp4') ||
        lower.endsWith('.mkv') ||
        lower.endsWith('.mov')) {
      return DriveFileType.video;
    }
    if (mime.startsWith('audio/') ||
        lower.endsWith('.mp3') ||
        lower.endsWith('.m4a') ||
        lower.endsWith('.wav') ||
        lower.endsWith('.flac')) {
      return DriveFileType.audio;
    }
    return DriveFileType.other;
  }
}

enum TransferStatus {
  none,
  queued,
  downloading,
  uploading,
  completed,
  failed,
}

class DriveFile {
  final int chatId;
  final int messageId;
  final int tdFileId;
  final String name;
  final String? customTitle;
  final String? mimeType;
  final DriveFileType type;
  final int sizeBytes;
  final DateTime createdAt;
  final DateTime? lastOpenedAt;
  final bool isStarred;
  final String? localPath;
  final TransferStatus transferStatus;
  final double transferProgress;

  const DriveFile({
    required this.chatId,
    required this.messageId,
    required this.tdFileId,
    required this.name,
    this.customTitle,
    this.mimeType,
    required this.type,
    required this.sizeBytes,
    required this.createdAt,
    this.lastOpenedAt,
    this.isStarred = false,
    this.localPath,
    this.transferStatus = TransferStatus.none,
    this.transferProgress = 0.0,
  });

  String get displayName =>
      (customTitle != null && customTitle!.trim().isNotEmpty)
          ? customTitle!
          : name;

  bool get isOfflineAvailable =>
      localPath != null &&
      localPath!.isNotEmpty &&
      transferStatus == TransferStatus.completed;

  DriveFile copyWith({
    int? chatId,
    int? messageId,
    int? tdFileId,
    String? name,
    String? customTitle,
    bool clearCustomTitle = false,
    String? mimeType,
    DriveFileType? type,
    int? sizeBytes,
    DateTime? createdAt,
    DateTime? lastOpenedAt,
    bool? isStarred,
    String? localPath,
    bool clearLocalPath = false,
    TransferStatus? transferStatus,
    double? transferProgress,
  }) {
    return DriveFile(
      chatId: chatId ?? this.chatId,
      messageId: messageId ?? this.messageId,
      tdFileId: tdFileId ?? this.tdFileId,
      name: name ?? this.name,
      customTitle: clearCustomTitle ? null : (customTitle ?? this.customTitle),
      mimeType: mimeType ?? this.mimeType,
      type: type ?? this.type,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      createdAt: createdAt ?? this.createdAt,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
      isStarred: isStarred ?? this.isStarred,
      localPath: clearLocalPath ? null : (localPath ?? this.localPath),
      transferStatus: transferStatus ?? this.transferStatus,
      transferProgress: transferProgress ?? this.transferProgress,
    );
  }
}
