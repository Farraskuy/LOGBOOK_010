import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:logbook_010/features/auth/models/user_model.dart';
import 'package:logbook_010/features/services/mongo_services.dart';
import 'package:logbook_010/helpers/log_helpers.dart';
import 'package:mongo_dart/mongo_dart.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final String _userKey = 'current_user_data';

  UserModel? _currentUser;
  bool _isGuest = false;

  UserModel? get currentUser => _currentUser;
  bool get isGuest => _isGuest;

  Future<void> initAuth() async {
    try {
      final String? userData = await _storage.read(key: _userKey);
      if (userData != null) {
        _currentUser = UserModel.fromMap(json.decode(userData));
        _isGuest = false;
        await LogHelper.writeLog(
          "AUTH: User logged in as ${_currentUser?.username}",
          source: "auth_service.dart",
        );
      } else {
        _isGuest = true;
        await LogHelper.writeLog(
          "AUTH: Starting as Guest",
          source: "auth_service.dart",
        );
      }
    } catch (e) {
      _isGuest = true;
      await LogHelper.writeLog(
        "AUTH: Failed to read secure storage - $e",
        source: "auth_service.dart",
        level: 1,
      );
    }
  }

  /// Login menggunakan API (mengakses database Mongo)
  Future<UserModel?> login(String username, String password) async {
    try {
      final userList = await MongoService().fetch(
        'users',
        where.eq('username', username),
      );
      if (userList.isNotEmpty && userList[0]['password'] == password) {
        final user = UserModel.fromMap(userList[0]);
        await _saveUser(user);
        return user;
      }
      return null;
    } catch (e) {
      await LogHelper.writeLog(
        "AUTH: Login failed - $e",
        source: "auth_service.dart",
        level: 1,
      );
      return null;
    }
  }

  /// Registrasi menggunakan API (mengakses database Mongo)
  Future<UserModel?> register(
    String username,
    String password, {
    String? role,
  }) async {
    try {
      // Check if username exists
      final checkUser = await MongoService().fetch(
        'users',
        where.eq('username', username),
      );
      if (checkUser.isNotEmpty) {
        throw Exception("Username sudah digunakan");
      }

      final newUserMap = {
        '_id': ObjectId(),
        'username': username,
        'password': password,
        'role': role ?? 'user',
        'createdAt': DateTime.now().toIso8601String(),
      };

      await MongoService().insert('users', newUserMap);

      final user = UserModel.fromMap(newUserMap);
      await _saveUser(user);
      return user;
    } catch (e) {
      await LogHelper.writeLog(
        "AUTH: Register failed - $e",
        source: "auth_service.dart",
        level: 1,
      );
      rethrow;
    }
  }

  /// Simpan sesi user secara lokal setelah berhasil login/register
  Future<void> _saveUser(UserModel user) async {
    _currentUser = user;
    _isGuest = false;
    await _storage.write(key: _userKey, value: json.encode(user.toMap()));
    await LogHelper.writeLog(
      "AUTH: Sesi user disimpan",
      source: "auth_service.dart",
    );
  }

  /// Logout - menghapus sesi
  Future<void> logout() async {
    _currentUser = null;
    _isGuest = true;
    await _storage.delete(key: _userKey);
    await LogHelper.writeLog(
      "AUTH: User logout, Session cleared",
      source: "auth_service.dart",
    );
  }

  /// Masuk sebagai Guest secara eksplisit
  Future<void> loginAsGuest() async {
    _currentUser = null;
    _isGuest = true;
    await _storage.delete(key: _userKey);
    await LogHelper.writeLog(
      "AUTH: Logged in as Guest",
      source: "auth_service.dart",
    );
  }
  


}
