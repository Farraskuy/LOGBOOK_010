import 'package:flutter_test/flutter_test.dart';
import 'package:logbook_010/features/logbook/log_controller.dart';
import 'package:logbook_010/features/services/auth_service.dart';
import 'package:logbook_010/features/services/local_db_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';
import 'dart:io';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Module 3 - Save Data to Disk Tests (LogController Offline)', () {
    late LogController controller;
    late AuthService authService;
    late LocalDatabaseService localDb;

    setUpAll(() async {
      FlutterSecureStorage.setMockInitialValues({});
      HttpOverrides.global = null;
      Hive.init(Directory.current.path);

      authService = AuthService();
      localDb = LocalDatabaseService();
    });

    tearDown(() async {
      try {
        await localDb.clearBox('guest_logs');
        await localDb.clearBox('offline_logs');
        controller.dispose();
      } catch (_) {}
    });

    test(
      'Save data to local (guest) when connection is lost',
      () async {
        await authService.loginAsGuest();
        dotenv.clean(); // Simulasi no internet
        controller = LogController();

        await controller.addLog('Guest Log', 'Desc guest', 'Cat1');

        final dbData = await localDb.fetchAll('guest_logs');
        expect(dbData.length, greaterThanOrEqualTo(1));
        expect(dbData.last['title'], 'Guest Log');
      },
    );

    test(
      'Save data to local (auth user) when connection is lost',
      () async {
        await const FlutterSecureStorage().write(
          key: 'user',
          value: '{"_id":"test12345678901234567890","username":"tester"}',
        );
        await authService.initAuth(); // offline mocking

        dotenv.clean();
        controller = LogController();

        await controller.addLog('Offline Log', 'Desc offline', 'Cat2');

        final dbData = await localDb.fetchAll('offline_logs');
        expect(dbData.length, greaterThanOrEqualTo(1));
        expect(dbData.last['title'], 'Offline Log');
        expect(
          dbData.last['isSynced'],
          false,
        ); // Must be natively captured locally
      },
    );

    test('Update data lokal (guest offline)', () async {
      await authService.loginAsGuest();
      dotenv.clean();
      controller = LogController();

      await controller.addLog('Log 1', 'Desc 1', 'Cat1');
      await Future.delayed(const Duration(milliseconds: 100));

      await controller.updateLog(0, 'Log 1 Updated', 'Desc updated', 'Cat1');
      final dbData = await localDb.fetchAll('guest_logs');
      expect(dbData.last['title'], 'Log 1 Updated');
    });

    test('Delete data lokal (guest offline)', () async {
      await authService.loginAsGuest();
      dotenv.clean();
      controller = LogController();

      await controller.addLog('Log Delete', 'Desc delete', 'Cat1');
      expect(controller.allLogsNotifier.value.length, 1);

      await controller.removeLog(0);
      expect(controller.allLogsNotifier.value.length, 0);

      final dbData = await localDb.fetchAll('guest_logs');
      expect(dbData.isEmpty, true);
    });

    test(
      'Try to addLog with closed database',
      () async {
        await authService.loginAsGuest();
        controller = LogController();

        final b = await Hive.openBox('guest_logs');
        await b.close(); // Force exception when LogController tries to write

        await controller.addLog('X', 'Y', 'Z');
        expect(
          controller.allLogsNotifier.value.isEmpty,
          true,
        ); 
      },
    );
  });
}
