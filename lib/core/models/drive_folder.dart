class DriveFolder {
  final int chatId;
  final String title;
  final bool isSavedMessages;
  final int itemCount;
  final DateTime updatedAt;

  const DriveFolder({
    required this.chatId,
    required this.title,
    this.isSavedMessages = false,
    this.itemCount = 0,
    required this.updatedAt,
  });

  DriveFolder copyWith({
    int? chatId,
    String? title,
    bool? isSavedMessages,
    int? itemCount,
    DateTime? updatedAt,
  }) {
    return DriveFolder(
      chatId: chatId ?? this.chatId,
      title: title ?? this.title,
      isSavedMessages: isSavedMessages ?? this.isSavedMessages,
      itemCount: itemCount ?? this.itemCount,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class ActivityEvent {
  final int? id;
  final int chatId;
  final int messageId;
  final String fileName;
  final String action;
  final DateTime timestamp;

  const ActivityEvent({
    this.id,
    required this.chatId,
    required this.messageId,
    required this.fileName,
    required this.action,
    required this.timestamp,
  });
}
