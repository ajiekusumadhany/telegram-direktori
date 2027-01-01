import 'dart:async';
import '../../core/storage/secure_creds_store.dart';

abstract class TdlibClient {
  Stream<Map<String, dynamic>> get updates;
  Future<void> start(
    TelegramCredentials creds,
    String dbDir,
    String encryptionKey,
  );
  Future<Map<String, dynamic>> send(Map<String, dynamic> request);
  Future<void> dispose();
}

class FakeTdlibClient implements TdlibClient {
  final _controller = StreamController<Map<String, dynamic>>.broadcast();
  final List<Map<String, dynamic>> sentRequests = [];
  Map<String, dynamic> Function(Map<String, dynamic> request)? onSend;

  @override
  Stream<Map<String, dynamic>> get updates => _controller.stream;

  void emit(Map<String, dynamic> event) => _controller.add(event);

  @override
  Future<void> start(
    TelegramCredentials creds,
    String dbDir,
    String encryptionKey,
  ) async {
    _controller.add({
      '@type': 'updateAuthorizationState',
      'authorization_state': {'@type': 'authorizationStateWaitPhoneNumber'},
    });
  }

  @override
  Future<Map<String, dynamic>> send(Map<String, dynamic> request) async {
    sentRequests.add(request);
    if (onSend != null) return onSend!(request);
    return {'@type': 'ok'};
  }

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}
