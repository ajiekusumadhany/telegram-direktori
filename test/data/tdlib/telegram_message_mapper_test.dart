import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_drive/core/models/drive_file.dart';
import 'package:telegram_drive/data/tdlib/telegram_message_mapper.dart';

void main() {
  test('filters out text, sticker, and voice note messages', () {
    expect(
      TelegramMessageMapper.mapMessage({
        'id': 1,
        'chat_id': 10,
        'date': 1700000000,
        'content': {'@type': 'messageText'},
      }),
      isNull,
    );
    expect(
      TelegramMessageMapper.mapMessage({
        'id': 2,
        'chat_id': 10,
        'date': 1700000000,
        'content': {'@type': 'messageSticker'},
      }),
      isNull,
    );
    expect(
      TelegramMessageMapper.mapMessage({
        'id': 3,
        'chat_id': 10,
        'date': 1700000000,
        'content': {'@type': 'messageVoiceNote'},
      }),
      isNull,
    );
  });

  test('maps messageDocument to DriveFile with inferred DriveFileType', () {
    final file = TelegramMessageMapper.mapMessage({
      'id': 4,
      'chat_id': 10,
      'date': 1700000000,
      'content': {
        '@type': 'messageDocument',
        'document': {
          'file_name': 'Monthly Revenue.xlsx',
          'mime_type':
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          'document': {
            'id': 77,
            'size': 20480,
            'local': {'is_downloading_completed': false, 'path': ''},
          },
        },
      },
    });
    expect(file, isNotNull);
    expect(file!.name, 'Monthly Revenue.xlsx');
    expect(file.type, DriveFileType.sheet);
    expect(file.tdFileId, 77);
  });
}
