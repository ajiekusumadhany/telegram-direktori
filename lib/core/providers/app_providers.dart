import 'dart:async';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../data/local/drive_database.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/drive_repository.dart';
import '../../data/tdlib/tdlib_client.dart';
import '../../data/tdlib/tdlib_ffi_client.dart';
import '../models/drive_file.dart';
import '../models/drive_folder.dart';
import '../storage/secure_creds_store.dart';

class AppBackend {
  final TdlibClient tdlib;
  final SecureCredsStore credsStore;
  final DriveDatabase db;
  final AuthRepository authRepository;
  final DriveRepository driveRepository;

  AppBackend({
    required this.tdlib,
    required this.credsStore,
    required this.db,
    required this.authRepository,
    required this.driveRepository,
  });

  Future<void> dispose() async {
    await authRepository.dispose();
    await driveRepository.dispose();
    await tdlib.dispose();
    await db.close();
  }
}

final appBackendProvider = FutureProvider<AppBackend>((ref) async {
  final supportDir = await getApplicationSupportDirectory();
  final tdlibDir = p.join(supportDir.path, 'tdlib');
  final dbPath = p.join(supportDir.path, 'telegram_drive.db');

  final tdlib = TdlibFfiClient();
  final credsStore = FlutterSecureCredsStore();
  final db = await DriveDatabase.open(path: dbPath);

  final authRepo = AuthRepository(
    tdlib: tdlib,
    credsStore: credsStore,
    dbDir: tdlibDir,
    onClearLocalData: () async {
      await db.clearAllData();
      final dir = Directory(tdlibDir);
      if (await dir.exists()) {
        try {
          await dir.delete(recursive: true);
        } catch (_) {}
      }
    },
  );
  final driveRepo = DriveRepository(tdlib: tdlib, db: db);

  await authRepo.initialize();

  final backend = AppBackend(
    tdlib: tdlib,
    credsStore: credsStore,
    db: db,
    authRepository: authRepo,
    driveRepository: driveRepo,
  );

  ref.onDispose(() {
    backend.dispose();
  });

  return backend;
});

final authStepStreamProvider = StreamProvider<AuthStep>((ref) async* {
  final backend = await ref.watch(appBackendProvider.future);
  yield backend.authRepository.currentStep;
  yield* backend.authRepository.authState;
});

final driveRefreshTickProvider = StateProvider<int>((ref) => 0);

final driveFoldersProvider = FutureProvider<List<DriveFolder>>((ref) async {
  ref.watch(driveRefreshTickProvider);
  final backend = await ref.watch(appBackendProvider.future);
  return backend.db.getFolders();
});

final driveFilesProvider = FutureProvider<List<DriveFile>>((ref) async {
  ref.watch(driveRefreshTickProvider);
  final backend = await ref.watch(appBackendProvider.future);
  return backend.db.getSuggestedFiles(limit: 200);
});

final driveActivitiesProvider =
    FutureProvider<List<ActivityEvent>>((ref) async {
  ref.watch(driveRefreshTickProvider);
  final backend = await ref.watch(appBackendProvider.future);
  return backend.db.getRecentActivity();
});
