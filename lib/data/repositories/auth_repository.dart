import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/storage/secure_creds_store.dart';
import '../tdlib/tdlib_client.dart';

enum AuthStep {
  needsApiCredentials,
  needsPhone,
  needsCode,
  needsPassword,
  ready,
}

final authStepProvider = StateProvider<AuthStep>(
  (ref) => AuthStep.needsApiCredentials,
);

class AuthRepository {
  final TdlibClient _tdlib;
  final SecureCredsStore _credsStore;
  final String _dbDir;
  final Future<void> Function()? _onClearLocalData;
  final _stepController = StreamController<AuthStep>.broadcast();
  AuthStep _currentStep = AuthStep.needsApiCredentials;
  StreamSubscription<Map<String, dynamic>>? _sub;

  AuthRepository({
    required TdlibClient tdlib,
    required SecureCredsStore credsStore,
    required String dbDir,
    Future<void> Function()? onClearLocalData,
  })  : _tdlib = tdlib,
        _credsStore = credsStore,
        _dbDir = dbDir,
        _onClearLocalData = onClearLocalData {
    _sub = _tdlib.updates.listen(_handleUpdate);
  }

  Stream<AuthStep> get authState => _stepController.stream;
  AuthStep get currentStep => _currentStep;

  static const int _envApiId = int.fromEnvironment('TELEGRAM_API_ID');
  static const String _envApiHash = String.fromEnvironment('TELEGRAM_API_HASH');

  Future<void> initialize() async {
    var creds = await _credsStore.loadCredentials();
    if (creds == null && _envApiId > 0 && _envApiHash.isNotEmpty) {
      creds = const TelegramCredentials(
        apiId: _envApiId,
        apiHash: _envApiHash,
      );
      await _credsStore.saveCredentials(creds);
    }
    if (creds == null) {
      _emit(AuthStep.needsApiCredentials);
      return;
    }
    final key = await _credsStore.getOrCreateDbKey();
    await _tdlib.start(creds, _dbDir, key);
  }

  Future<void> submitApiCredentials(int apiId, String apiHash) async {
    final creds = TelegramCredentials(apiId: apiId, apiHash: apiHash.trim());
    await _credsStore.saveCredentials(creds);
    final key = await _credsStore.getOrCreateDbKey();
    await _tdlib.start(creds, _dbDir, key);
  }

  Future<void> submitPhone(String phone) async {
    await _tdlib.send({
      '@type': 'setAuthenticationPhoneNumber',
      'phone_number': phone.trim(),
    });
  }

  Future<void> submitCode(String code) async {
    await _tdlib.send({
      '@type': 'checkAuthenticationCode',
      'code': code.trim(),
    });
  }

  Future<void> submitPassword(String password) async {
    await _tdlib.send({
      '@type': 'checkAuthenticationPassword',
      'password': password,
    });
  }

  Future<void> logout() async {
    try {
      await _tdlib.send({'@type': 'logOut'});
    } catch (_) {
      // Tetap bersihkan kredensial lokal walau logOut gagal/offline.
    }
    await _credsStore.clearAll();
    if (_onClearLocalData != null) {
      await _onClearLocalData();
    }
    _emit(AuthStep.needsApiCredentials);
  }

  void _handleUpdate(Map<String, dynamic> event) {
    if (event['@type'] != 'updateAuthorizationState') return;
    final state = event['authorization_state'] as Map<String, dynamic>?;
    final type = state?['@type'] as String?;
    switch (type) {
      case 'authorizationStateWaitPhoneNumber':
        _emit(AuthStep.needsPhone);
        break;
      case 'authorizationStateWaitCode':
        _emit(AuthStep.needsCode);
        break;
      case 'authorizationStateWaitPassword':
        _emit(AuthStep.needsPassword);
        break;
      case 'authorizationStateReady':
        _emit(AuthStep.ready);
        break;
      case 'authorizationStateClosed':
        _emit(AuthStep.needsApiCredentials);
        break;
    }
  }

  void _emit(AuthStep step) {
    _currentStep = step;
    if (!_stepController.isClosed) {
      _stepController.add(step);
    }
  }

  Future<void> dispose() async {
    await _sub?.cancel();
    await _stepController.close();
  }
}
