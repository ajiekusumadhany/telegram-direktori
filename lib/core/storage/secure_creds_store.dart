import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TelegramCredentials {
  final int apiId;
  final String apiHash;

  const TelegramCredentials({
    required this.apiId,
    required this.apiHash,
  });
}

abstract class SecureCredsStore {
  Future<TelegramCredentials?> loadCredentials();
  Future<void> saveCredentials(TelegramCredentials creds);
  Future<String> getOrCreateDbKey();
  Future<void> clearAll();
}

class FlutterSecureCredsStore implements SecureCredsStore {
  static const _kApiId = 'tg_api_id';
  static const _kApiHash = 'tg_api_hash';
  static const _kDbKey = 'tdlib_db_key';

  final FlutterSecureStorage _storage;

  FlutterSecureCredsStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<TelegramCredentials?> loadCredentials() async {
    final idStr = await _storage.read(key: _kApiId);
    final hash = await _storage.read(key: _kApiHash);
    if (idStr == null || hash == null || hash.isEmpty) return null;
    final id = int.tryParse(idStr);
    if (id == null) return null;
    return TelegramCredentials(apiId: id, apiHash: hash);
  }

  @override
  Future<void> saveCredentials(TelegramCredentials creds) async {
    await _storage.write(key: _kApiId, value: creds.apiId.toString());
    await _storage.write(key: _kApiHash, value: creds.apiHash);
  }

  @override
  Future<String> getOrCreateDbKey() async {
    final existing = await _storage.read(key: _kDbKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final key = _generateRandomHexKey(32);
    await _storage.write(key: _kDbKey, value: key);
    return key;
  }

  @override
  Future<void> clearAll() async {
    await _storage.delete(key: _kApiId);
    await _storage.delete(key: _kApiHash);
    await _storage.delete(key: _kDbKey);
  }
}

class InMemorySecureCredsStore implements SecureCredsStore {
  TelegramCredentials? _creds;
  String? _dbKey;

  @override
  Future<TelegramCredentials?> loadCredentials() async => _creds;

  @override
  Future<void> saveCredentials(TelegramCredentials creds) async {
    _creds = creds;
  }

  @override
  Future<String> getOrCreateDbKey() async {
    _dbKey ??= _generateRandomHexKey(32);
    return _dbKey!;
  }

  @override
  Future<void> clearAll() async {
    _creds = null;
    _dbKey = null;
  }
}

String _generateRandomHexKey(int byteLength) {
  final rng = Random.secure();
  final bytes = List<int>.generate(byteLength, (_) => rng.nextInt(256));
  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}
