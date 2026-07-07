import 'package:logbook_010/features/auth/models/user_model.dart';
import 'package:logbook_010/features/services/auth_service.dart';

class LoginController {
  int _failedAttempts = 0;
  DateTime? _lockoutEndTime;
  UserModel? _user;

  String? validate(String username, String password) {
    if (username.trim().isEmpty || password.trim().isEmpty) {
      return 'Username dan Password tidak boleh kosong';
    }
    return null;
  }

  bool isLockedOut() {
    if (_lockoutEndTime != null) {
      if (DateTime.now().isBefore(_lockoutEndTime!)) {
        return true;
      } else {
        // Lockout expired
        _lockoutEndTime = null;
        _failedAttempts = 0;
        return false;
      }
    }
    return false;
  }

  Future<UserModel?> login(String username, String password) async {
    if (isLockedOut()) {
      return null;
    }

    final user = await AuthService().login(username, password);

    if (user != null) {
      _failedAttempts = 0;
      _user = user;
      return user;
    } else {
      _failedAttempts++;
      if (_failedAttempts >= 3) {
        _lockoutEndTime = DateTime.now().add(const Duration(seconds: 10));
      }
      return null;
    }
  }

  Future<void> loginAsGuest() async {
    await AuthService().loginAsGuest();
  }

  int get remainingSeconds {
    if (_lockoutEndTime != null) {
      final remaining = _lockoutEndTime!.difference(DateTime.now()).inSeconds;
      return remaining > 0 ? remaining : 0;
    }
    return 0;
  }
}
