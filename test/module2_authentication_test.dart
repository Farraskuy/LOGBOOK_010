import 'package:flutter_test/flutter_test.dart';
import 'package:logbook_010/features/auth/auth_controller.dart';
import 'package:logbook_010/features/services/mongo_services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mongo_dart/mongo_dart.dart';
import 'dart:io';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Module 2 - AuthController Tests (Real DB)', () {
    late AuthController controller;
    late MongoService mongo;

    setUpAll(() async {
      FlutterSecureStorage.setMockInitialValues({});
      HttpOverrides.global = null;
      await dotenv.load(fileName: '.env');

      mongo = MongoService();
      await mongo.connect();

      final col = await mongo.getSafeCollection('users');
      await col.remove(where.eq('username', 'test_auth_user'));
      await col.remove(where.eq('username', 'guest_to_reg_user'));
    });

    tearDownAll(() async {
      try {
        final col = await mongo.getSafeCollection('users');
        await col.remove(where.eq('username', 'test_auth_user'));
        await col.remove(where.eq('username', 'guest_to_reg_user'));
        await mongo.close();
      } catch (_) {}
    });

    setUp(() {
      controller = AuthController();
    });

    test('1. Validations branch coverage', () {
      expect(controller.validateLogin('', 'pass'), isNotNull);
      expect(controller.validateLogin('user', ''), isNotNull);
      expect(controller.validateLogin('user', 'pass'), isNull);

      expect(controller.validateRegister('', 'p', 'p'), isNotNull);
      expect(controller.validateRegister('u', 'p1', 'p2'), isNotNull);
      expect(controller.validateRegister('u', 'p', 'p'), isNull);
    });

    test('2. Register normal user', () async {
      final user = await controller.register('test_auth_user', 'pass123');
      expect(user, isNotNull, reason: 'Register should return UserModel');
      expect(user!.username, 'test_auth_user');
      expect(controller.isGuest, isFalse);
    });

    test('3. Login normal user and verify active session', () async {
      final user = await controller.login('test_auth_user', 'pass123');
      expect(user, isNotNull);
      expect(controller.currentUser?.username, 'test_auth_user');
      expect(controller.isGuest, isFalse);
    });

    test('4. Logout user', () async {
      await controller.logout();
      expect(controller.isGuest, isTrue);
      expect(controller.currentUser, isNull);
    });

    test('5. Login as Guest', () async {
      await controller.loginAsGuest();
      expect(controller.isGuest, isTrue);
    });

    test('6. Guest first then Register', () async {
      // Set to guest first
      await controller.loginAsGuest();
      expect(controller.isGuest, isTrue);

      // While guest, we register
      final user = await controller.register('guest_to_reg_user', 'pass123');
      expect(user, isNotNull);
      // Register automagically upgrades role out of Guest
      expect(controller.isGuest, isFalse);
      expect(controller.currentUser?.username, 'guest_to_reg_user');
    });

    test('7. login() branch: Failed logins triggering lockout', () async {
      expect(controller.isLockedOut(), isFalse);

      await controller.login('wrong_user_xxx', 'wrong_pass');
      expect(controller.isLockedOut(), isFalse);

      await controller.login('wrong_user_xxx', 'wrong_pass');
      expect(controller.isLockedOut(), isFalse);

      await controller.login('wrong_user_xxx', 'wrong_pass');
      expect(
        controller.isLockedOut(),
        isTrue,
      ); // Terkunci pada percobaan ketiga

      expect(controller.remainingSeconds, greaterThan(0));

      final res = await controller.login('wrong_user_xxx', 'wrong_pass');
      expect(
        res,
        isNull,
        reason: 'Must return null immediately when locked out',
      );
    });
  });
}
