import 'package:flutter_test/flutter_test.dart';
import 'package:logbook_010/features/logbook/log_controller.dart';
import 'package:logbook_010/features/services/auth_service.dart';
import 'package:logbook_010/features/services/local_db_service.dart';
import 'package:logbook_010/features/services/mongo_services.dart';
import 'package:mongo_dart/mongo_dart.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:hive/hive.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:io';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Asep and Budi Integration Scenario (Real Cloud DB)', () {
    late AuthService authService;
    LogController? logControllerAsep;
    LogController? logControllerBudi;
    late MongoService mongoService;
    late LocalDatabaseService localDb;

    setUpAll(() async {
      FlutterSecureStorage.setMockInitialValues({});
      HttpOverrides.global = null;
      await dotenv.load(fileName: '.env');
      Hive.init(Directory.current.path);

      authService = AuthService();
      mongoService = MongoService();
      localDb = LocalDatabaseService();

      await mongoService.connect();

      await mongoService.getSafeCollection('users').then((col) async {
        await col.remove(where.eq('username', 'asep'));
        await col.remove(where.eq('username', 'budi'));
      });
      await mongoService.getSafeCollection('logs').then((col) async {
        await col.remove(where.eq('title', 'Catatan Asep di Cloud'));
        await col.remove(where.eq('title', 'Catatan Budi Guest sync to Cloud'));
      });

      await localDb.clearBox('guest_logs');
      await localDb.clearBox('offline_logs');
    });

    tearDownAll(() async {
      logControllerAsep?.dispose();
      logControllerBudi?.dispose();
      await Hive.close();
      await mongoService.close();
    });

    test(
      'E2E integration: Asep (Online) and Budi (Guest -> Online Sync)',
      () async {
        final asep = await authService.register('asep', 'password123');
        expect(asep, isNotNull);
        expect(asep!.username, 'asep');
        expect(authService.isGuest, isFalse);

        logControllerAsep = LogController();
        await logControllerAsep!.initApp();

        await logControllerAsep!.addLog(
          'Catatan Asep di Cloud',
          'Ini otomatis masuk ke Module 4 karena dia online',
          'Asep_Cat',
        );

        final asepCloudLogs = await mongoService.fetch(
          'logs',
          where.eq('userId', asep.id),
        );
        expect(
          asepCloudLogs.isNotEmpty,
          isTrue,
          reason: "Log Asep tidak berhasil terupload ke MongoDb",
        );
        expect(asepCloudLogs.first['title'], 'Catatan Asep di Cloud');

        await authService.logout();

        await authService.loginAsGuest();
        expect(authService.isGuest, isTrue);

        logControllerBudi = LogController();
        await logControllerBudi!.initApp();

        await logControllerBudi!.addLog(
          'Catatan Budi Guest sync to Cloud',
          'Saya dari local disk dan akan di sync nanti',
          'Budi_Cat',
        );

        final guestBox = await localDb.fetchAll('guest_logs');
        expect(
          guestBox.isNotEmpty,
          isTrue,
          reason: "Log budi sebagai guest tidak masuk ke Hive",
        );
        expect(guestBox.first['title'], 'Catatan Budi Guest sync to Cloud');

        final existingBudiLogCloud = await mongoService.fetch(
          'logs',
          where.eq('title', 'Catatan Budi Guest sync to Cloud'),
        );
        expect(
          existingBudiLogCloud.isEmpty,
          isTrue,
          reason:
              "Seharusnya record ini belum masuk ke cloud karena belum di sync",
        );

        final budi = await authService.register('budi', 'password123');
        expect(budi, isNotNull);
        expect(authService.isGuest, isFalse);

        await logControllerBudi!.initApp();

        final clearedGuestBox = await localDb.fetchAll('guest_logs');
        expect(
          clearedGuestBox.isEmpty,
          isTrue,
          reason: "Guest logs box tidak dikosongkan setelah di sync",
        );

        final syncedCloudLogs = await mongoService.fetch(
          'logs',
          where.eq('userId', budi!.id),
        );
        expect(
          syncedCloudLogs.isNotEmpty,
          isTrue,
          reason:
              "Log Guest Budi tidak di-sinkronisasi ke cloud MongoDB setelah login online",
        );
        expect(
          syncedCloudLogs.first['title'],
          'Catatan Budi Guest sync to Cloud',
        );
      },
    );
  });
}
