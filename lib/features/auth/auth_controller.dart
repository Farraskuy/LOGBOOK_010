import 'package:logbook_010/features/auth/models/user_model.dart';
import 'package:logbook_010/features/services/auth_service.dart';

class AuthController {
  final AuthService _authService;

  // Track consecutive failed logins
  static int _failedAttempts = 0;
  static DateTime? _lockoutUntil;

  AuthController({AuthService? authService})
    : _authService = authService ?? AuthService();

  String? validateLogin(String username, String password) {
    if (username.trim().isEmpty || password.trim().isEmpty) {
      return 'Username dan Password tidak boleh kosong';
    }
    return null;
  }

  String? validateRegister(
    String username,
    String password,
    String repeatPassword,
  ) {
    if (username.trim().isEmpty ||
        password.trim().isEmpty ||
        repeatPassword.trim().isEmpty) {
      return 'Semua field harus diisi';
    }
    if (password != repeatPassword) {
      return 'Password dan Ulangi Password tidak cocok';
    }
    return null;
  }

  bool isLockedOut() {
    if (_lockoutUntil == null) return false;
    if (DateTime.now().isAfter(_lockoutUntil!)) {
      _failedAttempts = 0;
      _lockoutUntil = null;
      return false;
    }
    return true;
  }

  int get remainingSeconds {
    if (_lockoutUntil == null) return 0;
    final diff = _lockoutUntil!.difference(DateTime.now()).inSeconds;
    return diff > 0 ? diff : 0;
  }

  Future<UserModel?> login(String username, String password) async {
    if (isLockedOut()) return null;

    final user = await _authService.login(username, password);

    if (user == null) {
      _failedAttempts++;
      if (_failedAttempts >= 3) {
        _lockoutUntil = DateTime.now().add(const Duration(minutes: 1));
      }
      return null;
    }

    _failedAttempts = 0;
    _lockoutUntil = null;
    return user;
  }

  Future<UserModel?> register(String username, String password) async {
    return await _authService.register(username, password);
  }

  Future<void> loginAsGuest() async {
    await _authService.loginAsGuest();
  }

  Future<void> logout() async {
    await _authService.logout();
  }

  // Exposed properties
  bool get isGuest => _authService.isGuest;
  UserModel? get currentUser => _authService.currentUser;
}
