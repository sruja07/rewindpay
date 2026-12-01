import 'dart:async';

/// Simulated authentication service.
///
/// Provides login, signup, and password-reset simulations with a network-like
/// delay. Replace these implementations with real FastAPI backend calls when
/// authentication is integrated. This keeps UI and auth logic separated so the
/// screen is easy to wire to a backend later.
class AuthService {
  static const String _defaultMockPassword = 'password123';
  static String _currentPassword = _defaultMockPassword;

  /// Verifies [password] against the current mock session password.
  static bool verifyCurrentPassword(String password) {
    return password == _currentPassword;
  }

  /// Resets the stored mock session password back to its initial default.
  static void resetSession() {
    _currentPassword = _defaultMockPassword;
  }

  /// Simulates a login request.
  ///
  /// Returns [true] when the simulated credentials are accepted.
  static Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    await Future.delayed(const Duration(seconds: 2));
    // UI phase only: accept any non-empty input. Backend integration replaces this.
    if (identifier.isNotEmpty && password.isNotEmpty) {
      _currentPassword = password;
      return true;
    }
    return false;
  }

  /// Simulates a signup request.
  ///
  /// Returns [true] when the simulated account is created.
  static Future<bool> signup({
    required String fullName,
    required String mobile,
    required String email,
    required String password,
  }) async {
    await Future.delayed(const Duration(seconds: 2));
    _currentPassword = password;
    return true;
  }

  /// Simulates a password-reset request.
  ///
  /// Returns [true] when the reset email is "sent".
  static Future<bool> resetPassword({required String email}) async {
    await Future.delayed(const Duration(seconds: 2));
    return email.isNotEmpty;
  }
}
