import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'package:ffi/ffi.dart';
import '../../core/storage/secure_creds_store.dart';
import 'tdlib_client.dart';

typedef _TdCreateClientIdNative = Int32 Function();
typedef _TdCreateClientIdDart = int Function();

typedef _TdSendNative = Void Function(Int32 clientId, Pointer<Utf8> request);
typedef _TdSendDart = void Function(int clientId, Pointer<Utf8> request);

typedef _TdReceiveNative = Pointer<Utf8> Function(Double timeout);
typedef _TdReceiveDart = Pointer<Utf8> Function(double timeout);

class TdlibException implements Exception {
  final int code;
  final String message;

  TdlibException(this.code, this.message);

  @override
  String toString() => 'Telegram error ($code): $message';
}

class TdlibFfiClient implements TdlibClient {
  final _updatesController = StreamController<Map<String, dynamic>>.broadcast();
  final Map<String, Completer<Map<String, dynamic>>> _pending = {};
  int _extraCounter = 0;
  int? _clientId;
  Isolate? _receiveIsolate;
  ReceivePort? _receivePort;
  DynamicLibrary? _lib;
  _TdSendDart? _tdSend;

  @override
  Stream<Map<String, dynamic>> get updates => _updatesController.stream;

  DynamicLibrary _openLibrary() {
    if (Platform.isAndroid) return DynamicLibrary.open('libtdjson.so');
    if (Platform.isLinux) return DynamicLibrary.open('libtdjson.so');
    if (Platform.isMacOS) return DynamicLibrary.open('libtdjson.dylib');
    if (Platform.isWindows) return DynamicLibrary.open('tdjson.dll');
    return DynamicLibrary.process();
  }

  @override
  Future<void> start(
    TelegramCredentials creds,
    String dbDir,
    String encryptionKey,
  ) async {
    _receiveIsolate?.kill(priority: Isolate.immediate);
    _receiveIsolate = null;
    _receivePort?.close();
    _receivePort = null;
    _pending.clear();

    _lib ??= _openLibrary();
    final createClient = _lib!
        .lookupFunction<_TdCreateClientIdNative, _TdCreateClientIdDart>(
          'td_create_client_id',
        );
    _tdSend = _lib!.lookupFunction<_TdSendNative, _TdSendDart>('td_send');
    _clientId = createClient();

    _receivePort = ReceivePort();
    _receivePort!.listen((message) {
      if (message is String) {
        final decoded = jsonDecode(message) as Map<String, dynamic>;
        final extra = decoded['@extra'] as String?;
        if (extra != null && _pending.containsKey(extra)) {
          _pending.remove(extra)!.complete(decoded);
        } else {
          _updatesController.add(decoded);
        }
      }
    });

    _receiveIsolate = await Isolate.spawn(_receiveLoop, _receivePort!.sendPort);

    await send({
      '@type': 'setTdlibParameters',
      'database_directory': dbDir,
      'files_directory': dbDir,
      'use_file_database': true,
      'use_chat_info_database': true,
      'use_message_database': true,
      'use_secret_chats': false,
      'api_id': creds.apiId,
      'api_hash': creds.apiHash,
      'system_language_code': 'id',
      'device_model': Platform.operatingSystem,
      'system_version': Platform.operatingSystemVersion,
      'application_version': '1.0.0',
      'database_encryption_key': base64Encode(utf8.encode(encryptionKey)),
    });
  }

  static void _receiveLoop(SendPort sendPort) {
    final lib = Platform.isAndroid || Platform.isLinux
        ? DynamicLibrary.open('libtdjson.so')
        : Platform.isWindows
            ? DynamicLibrary.open('tdjson.dll')
            : DynamicLibrary.process();
    final receive =
        lib.lookupFunction<_TdReceiveNative, _TdReceiveDart>('td_receive');
    while (true) {
      final ptr = receive(1.0);
      if (ptr != nullptr) {
        sendPort.send(ptr.toDartString());
      }
    }
  }

  @override
  Future<Map<String, dynamic>> send(Map<String, dynamic> request) async {
    final clientId = _clientId;
    final tdSend = _tdSend;
    if (clientId == null || tdSend == null) {
      throw StateError('TdlibFfiClient has not been started.');
    }
    final extra = 'req_${++_extraCounter}';
    final payload = Map<String, dynamic>.from(request)..['@extra'] = extra;
    final completer = Completer<Map<String, dynamic>>();
    _pending[extra] = completer;

    final ptr = jsonEncode(payload).toNativeUtf8();
    try {
      tdSend(clientId, ptr);
    } finally {
      calloc.free(ptr);
    }
    final response = await completer.future.timeout(
      const Duration(seconds: 20),
      onTimeout: () {
        _pending.remove(extra);
        throw TdlibException(408, 'Koneksi ke Telegram timeout. Periksa internet Anda.');
      },
    );
    if (response['@type'] == 'error') {
      throw TdlibException(
        (response['code'] as num?)?.toInt() ?? 0,
        (response['message'] as String?) ?? 'Terjadi kesalahan pada Telegram',
      );
    }
    return response;
  }

  @override
  Future<void> dispose() async {
    _receiveIsolate?.kill(priority: Isolate.immediate);
    _receivePort?.close();
    await _updatesController.close();
  }
}
