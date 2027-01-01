import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_drive/core/storage/secure_creds_store.dart';

void main() {
  test('SecureCredsStore persists credentials and generates stable DB key', () async {
    final store = InMemorySecureCredsStore();
    expect(await store.loadCredentials(), isNull);

    await store.saveCredentials(
      const TelegramCredentials(apiId: 12345, apiHash: 'abc123'),
    );
    final loaded = await store.loadCredentials();
    expect(loaded?.apiId, 12345);
    expect(loaded?.apiHash, 'abc123');

    final key1 = await store.getOrCreateDbKey();
    final key2 = await store.getOrCreateDbKey();
    expect(key1, isNotEmpty);
    expect(key1, key2);
  });
}
