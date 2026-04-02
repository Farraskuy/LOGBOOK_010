import 'package:flutter_test/flutter_test.dart';
import 'package:logbook_010/features/logbook/log_controller.dart';
import 'package:logbook_010/features/services/auth_service.dart';
import 'package:logbook_010/features/services/local_db_service.dart';
import 'package:logbook_010/features/services/mongo_services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';
import 'package:mongo_dart/mongo_dart.dart';
import 'dart:io';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(
    'Module 4 - Save Data to Cloud Service Tests (LogController Online)',
    () {
      late LogController controller;
      late AuthService authService;
      late MongoService mongo;

      setUpAll(() async {
        FlutterSecureStorage.setMockInitialValues({});
        HttpOverrides.global = null;
        Hive.init(Directory.current.path);

        await dotenv.load(fileName: '.env');
        mongo = MongoService();
        await mongo.connect();

        authService = AuthService();
        final user = await authService.register('test_cloud_user', 'pass123');
        if (user == null) {
          await authService.login('test_cloud_user', 'pass123');
        }

        final col = await mongo.getSafeCollection('logs');
        await col.remove(where.eq('userId', authService.currentUser!.id));
      });

      tearDownAll(() async {
        try {
          final col = await mongo.getSafeCollection('logs');
          await col.remove(where.eq('userId', authService.currentUser!.id));
          await mongo.close();
        } catch (_) {}
      });

      setUp(() async {
        controller = LogController();
        await Future.delayed(
          const Duration(milliseconds: 100),
        ); // biarkan controller sync
      });

      // ============================================
      // Test Positif
      // ============================================
      test('Positif - Menyimpan data log baru ke cloud database', () async {
        final countBefore = await mongo.fetch(
          'logs',
          where.eq('userId', authService.currentUser!.id),
        );

        await controller.addLog('Cloud Log', 'Saved to Mongo', 'CloudCat');
        await Future.delayed(const Duration(seconds: 1)); // network roundtrip

        final countAfter = await mongo.fetch(
          'logs',
          where.eq('userId', authService.currentUser!.id),
        );
        expect(countAfter.length, countBefore.length + 1);
        expect(countAfter.last['title'], 'Cloud Log');
      });

      test(
        'Positif - Memperbarui data log yang ada di cloud database',
        () async {
          await Future.delayed(const Duration(milliseconds: 500));
          await controller.updateLog(
            0,
            'Cloud Log Updated',
            'Updated Desc',
            'CloudCat',
          );

          await Future.delayed(const Duration(seconds: 1));
          final countAfter = await mongo.fetch(
            'logs',
            where.eq('userId', authService.currentUser!.id),
          );
          expect(countAfter.last['title'], 'Cloud Log Updated');
        },
      );

      test('Positif - Menghapus data log dari cloud database', () async {
        final countBefore = await mongo.fetch(
          'logs',
          where.eq('userId', authService.currentUser!.id),
        );
        expect(countBefore.isNotEmpty, true);

        await controller.removeLog(0);

        await Future.delayed(const Duration(seconds: 1));
        final countAfter = await mongo.fetch(
          'logs',
          where.eq('userId', authService.currentUser!.id),
        );
        expect(countAfter.length, countBefore.length - 1);
      });

      // ============================================
      // Test Negatif
      // ============================================
      test('Negatif - Data ganda ekstrem tidak crash', () async {
        final largeString = List.filled(5000, 'A').join();
        await controller.addLog('Bad Data', largeString, 'Cat');
        await Future.delayed(const Duration(seconds: 1));
        final fetched = await mongo.fetch(
          'logs',
          where.eq('title', 'Bad Data'),
        );
        expect(fetched.isNotEmpty, true);
      });
    },
  );
}
