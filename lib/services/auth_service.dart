import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/services/supabase_service.dart';

/// Categories of authentication failures surfaced to the UI.
///
/// Each category maps to a human friendly message while the original,
/// sanitized backend detail is preserved separately for development.
enum AuthErrorKind {
  none,
  emailAlreadyRegistered,
  invalidEmail,
  weakPassword,
  passwordMismatch,
  invalidCredentials,
  network,
  timeout,
  rateLimited,
  emailConfirmationRequired,
  profileCreationFailed,
  permissionDenied,
  signupDisabled,
  notConfigured,
  serverError,
  unknown,
}

/// Immutable result of an authentication operation.
class AuthResult {
  const AuthResult._({
    required this.success,
    required this.kind,
    required this.message,
    this.debugDetail,
    this.requiresEmailConfirmation = false,
    this.userId,
  });

  const AuthResult.success({String? userId})
      : this._(
          success: true,
          kind: AuthErrorKind.none,
          message: 'Success',
          userId: userId,
        );

  const AuthResult.failure({
    required AuthErrorKind kind,
    required String message,
    String? debugDetail,
  }) : this._(
          success: false,
          kind: kind,
          message: message,
          debugDetail: debugDetail,
        );

  /// Signup succeeded but the account still needs email confirmation before a
  /// session (and therefore the dashboard) is available.
  const AuthResult.emailConfirmationRequired({String? userId})
      : this._(
          success: true,
          kind: AuthErrorKind.emailConfirmationRequired,
          message:
              'Account created. Please check your email to confirm your address.',
          requiresEmailConfirmation: true,
          userId: userId,
        );

  final bool success;
  final AuthErrorKind kind;
  final String message;

  /// Sanitized backend detail (never contains passwords or tokens). Shown only
  /// in development builds to aid debugging.
  final String? debugDetail;
  final bool requiresEmailConfirmation;
  final String? userId;

  bool get isEmailConfirmationRequired => requiresEmailConfirmation;
}

/// Abstraction over the authentication backend so the real Supabase
/// implementation can be swapped for a fake in tests without ever faking
/// success in the shipped application.
abstract class AuthBackend {
  Future<AuthResult> signUp({
    required String fullName,
    required String mobile,
    required String email,
    required String password,
  });

  Future<AuthResult> signIn({required String email, required String password});

  Future<AuthResult> resetPassword({required String email});

  /// Ensures a `profiles` row exists for the currently authenticated user.
  /// Used as a recovery path for accounts created before a profile existed.
  Future<AuthResult> ensureProfile();

  Future<void> signOut();
}

/// Production [AuthBackend] backed by Supabase Auth + Postgres.
class SupabaseAuthBackend implements AuthBackend {
  const SupabaseAuthBackend();

  SupabaseClient? get _client => SupabaseService.instance.client;

  @override
  Future<AuthResult> signUp({
    required String fullName,
    required String mobile,
    required String email,
    required String password,
  }) async {
    final client = _client;
    if (client == null) {
      return const AuthResult.failure(
        kind: AuthErrorKind.notConfigured,
        message: 'Authentication is not configured. Please check the Supabase settings.',
        debugDetail: 'Supabase client unavailable (missing URL or publishable key).',
      );
    }

    final cleanEmail = email.trim();
    final cleanName = fullName.trim();
    final cleanPhone = mobile.trim();

    try {
      final res = await client.auth.signUp(
        email: cleanEmail,
        password: password,
        data: {
          'full_name': cleanName,
          'phone_number': cleanPhone,
        },
      );

      final user = res.user;
      if (user == null) {
        return const AuthResult.failure(
          kind: AuthErrorKind.unknown,
          message: 'Could not create your account. Please try again.',
          debugDetail: 'signUp returned no user and no session.',
        );
      }

      // With email confirmation enabled Supabase returns the user but no
      // session. The profile is created by the database trigger; the client
      // cannot (and must not) insert it without a session.
      if (res.session == null) {
        return AuthResult.emailConfirmationRequired(userId: user.id);
      }

      return AuthResult.success(userId: user.id);
    } on AuthException catch (e) {
      return _mapAuthException(e);
    } on PostgrestException catch (e) {
      return _mapPostgrestException(e);
    } on SocketException catch (e) {
      return _networkFailure(e);
    } on TimeoutException catch (e) {
      return AuthResult.failure(
        kind: AuthErrorKind.timeout,
        message: 'The request timed out. Please try again.',
        debugDetail: e.message,
      );
    } catch (e) {
      return _unknownFailure(e);
    }
  }

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    final client = _client;
    if (client == null) {
      return const AuthResult.failure(
        kind: AuthErrorKind.notConfigured,
        message: 'Authentication is not configured. Please check the Supabase settings.',
        debugDetail: 'Supabase client unavailable (missing URL or publishable key).',
      );
    }

    try {
      final res = await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      if (res.user != null && res.session != null) {
        return AuthResult.success(userId: res.user!.id);
      }
      return const AuthResult.failure(
        kind: AuthErrorKind.invalidCredentials,
        message: 'Incorrect email or password.',
        debugDetail: 'signInWithPassword returned no session.',
      );
    } on AuthException catch (e) {
      return _mapAuthException(e);
    } on SocketException catch (e) {
      return _networkFailure(e);
    } on TimeoutException catch (e) {
      return AuthResult.failure(
        kind: AuthErrorKind.timeout,
        message: 'The request timed out. Please try again.',
        debugDetail: e.message,
      );
    } catch (e) {
      return _unknownFailure(e);
    }
  }

  @override
  Future<AuthResult> resetPassword({required String email}) async {
    final client = _client;
    if (client == null) {
      return const AuthResult.failure(
        kind: AuthErrorKind.notConfigured,
        message: 'Authentication is not configured. Please check the Supabase settings.',
      );
    }
    try {
      await client.auth.resetPasswordForEmail(email.trim());
      return const AuthResult.success();
    } on AuthException catch (e) {
      return _mapAuthException(e);
    } on SocketException catch (e) {
      return _networkFailure(e);
    } on TimeoutException catch (e) {
      return AuthResult.failure(
        kind: AuthErrorKind.timeout,
        message: 'The request timed out. Please try again.',
        debugDetail: e.message,
      );
    } catch (e) {
      return _unknownFailure(e);
    }
  }

  @override
  Future<AuthResult> ensureProfile() async {
    final client = _client;
    if (client == null) {
      return const AuthResult.failure(
        kind: AuthErrorKind.notConfigured,
        message: 'Authentication is not configured.',
      );
    }
    final user = client.auth.currentUser;
    if (user == null) {
      return const AuthResult.failure(
        kind: AuthErrorKind.invalidCredentials,
        message: 'No active session.',
      );
    }

    final meta = user.userMetadata ?? const <String, dynamic>{};
    final fullName = (meta['full_name'] ?? '').toString();
    final phone = (meta['phone_number'] ?? '').toString();
    final email = user.email ?? '';

    try {
      // `ignoreDuplicates` keeps an existing (trigger-created) profile intact
      // and never creates a second row for the same user id.
      await client.from('profiles').upsert(
        {
          'id': user.id,
          'full_name': fullName,
          'email': email,
          'phone_number': phone.isEmpty ? null : phone,
        },
        onConflict: 'id',
        ignoreDuplicates: true,
      );
      return AuthResult.success(userId: user.id);
    } on PostgrestException catch (e) {
      return _mapPostgrestException(e);
    } on SocketException catch (e) {
      return _networkFailure(e);
    } on TimeoutException catch (e) {
      return AuthResult.failure(
        kind: AuthErrorKind.timeout,
        message: 'Could not load your profile. Please try again.',
        debugDetail: e.message,
      );
    } catch (e) {
      return _unknownFailure(e);
    }
  }

  @override
  Future<void> signOut() async {
    final client = _client;
    if (client == null) return;
    try {
      await client.auth.signOut();
    } catch (_) {
      // Signing out locally is best-effort; ignore network failures.
    }
  }

  // ---- Error mapping -------------------------------------------------------

  AuthResult _mapAuthException(AuthException e) {
    final code = (e.code ?? '').toLowerCase();
    final status = e.statusCode;
    final msg = e.message.toLowerCase();

    if (status == '429' ||
        code.contains('rate_limit') ||
        code == 'over_email_send_rate_limit' ||
        msg.contains('rate limit')) {
      return AuthResult.failure(
        kind: AuthErrorKind.rateLimited,
        message: 'Too many attempts. Please wait a few minutes and try again.',
        debugDetail: 'AuthException ${e.statusCode ?? ''} $code: ${e.message}',
      );
    }

    if (code.contains('email_exists') ||
        code.contains('user_already_exists') ||
        msg.contains('already registered') ||
        msg.contains('already been registered') ||
        msg.contains('duplicate')) {
      return AuthResult.failure(
        kind: AuthErrorKind.emailAlreadyRegistered,
        message: 'This email is already registered. Please log in instead.',
        debugDetail: 'AuthException ${e.statusCode ?? ''} $code: ${e.message}',
      );
    }

    if (code.contains('weak_password') || msg.contains('password should')) {
      return AuthResult.failure(
        kind: AuthErrorKind.weakPassword,
        message:
            'Password is too weak. Use at least 8 characters with letters and numbers.',
        debugDetail: 'AuthException ${e.statusCode ?? ''} $code: ${e.message}',
      );
    }

    if (code.contains('invalid_email') ||
        code.contains('email_address_invalid') ||
        msg.contains('invalid email') ||
        msg.contains('unable to validate email')) {
      return AuthResult.failure(
        kind: AuthErrorKind.invalidEmail,
        message: 'Enter a valid email address.',
        debugDetail: 'AuthException ${e.statusCode ?? ''} $code: ${e.message}',
      );
    }

    if (code.contains('email_not_confirmed') ||
        msg.contains('not confirmed') ||
        msg.contains('confirm')) {
      return AuthResult.failure(
        kind: AuthErrorKind.emailConfirmationRequired,
        message: 'Please confirm your email address before logging in.',
        debugDetail: 'AuthException ${e.statusCode ?? ''} $code: ${e.message}',
      );
    }

    if (code.contains('invalid_credentials') ||
        msg.contains('invalid login credentials')) {
      return AuthResult.failure(
        kind: AuthErrorKind.invalidCredentials,
        message: 'Incorrect email or password.',
        debugDetail: 'AuthException ${e.statusCode ?? ''} $code: ${e.message}',
      );
    }

    if (code.contains('signup_disabled') || msg.contains('signups not allowed')) {
      return AuthResult.failure(
        kind: AuthErrorKind.signupDisabled,
        message: 'New signups are currently disabled.',
        debugDetail: 'AuthException ${e.statusCode ?? ''} $code: ${e.message}',
      );
    }

    return AuthResult.failure(
      kind: AuthErrorKind.serverError,
      message: 'Something went wrong. Please try again later.',
      debugDetail: 'AuthException ${e.statusCode ?? ''} $code: ${e.message}',
    );
  }

  AuthResult _mapPostgrestException(PostgrestException e) {
    final code = e.code ?? '';
    if (code == '42501' || e.message.toLowerCase().contains('row-level security')) {
      return AuthResult.failure(
        kind: AuthErrorKind.permissionDenied,
        message: 'Permission denied while saving your profile. Please contact support.',
        debugDetail: 'Postgrest ${e.code ?? ''}: ${e.message} | details=${e.details} hint=${e.hint}',
      );
    }
    if (code == '23505') {
      return AuthResult.failure(
        kind: AuthErrorKind.emailAlreadyRegistered,
        message: 'This profile already exists.',
        debugDetail: 'Postgrest $code: ${e.message}',
      );
    }
    return AuthResult.failure(
      kind: AuthErrorKind.profileCreationFailed,
      message: 'Could not save your profile. Please try again.',
      debugDetail: 'Postgrest ${e.code ?? ''}: ${e.message} | details=${e.details} hint=${e.hint}',
    );
  }

  AuthResult _networkFailure(SocketException e) {
    return AuthResult.failure(
      kind: AuthErrorKind.network,
      message: 'Network unavailable. Check your internet connection and try again.',
      debugDetail: e.message,
    );
  }

  AuthResult _unknownFailure(Object e) {
    return AuthResult.failure(
      kind: AuthErrorKind.unknown,
      message: 'Something went wrong. Please try again.',
      debugDetail: e.toString(),
    );
  }
}

/// Authentication service backed by Supabase Auth when configured.
///
/// Thin, stateful wrapper around an [AuthBackend]. The password is retained
/// only in memory to support the "verify password to view balance" flow and is
/// never persisted or logged.
class AuthService {
  static AuthBackend _backend = const SupabaseAuthBackend();

  /// In-memory password for the active session (never persisted or logged).
  static String _currentPassword = '';

  /// Test seam: swap the backend (e.g. a fake) without touching production code
  /// paths. Production always uses [SupabaseAuthBackend].
  @visibleForTesting
  static void debugUseBackend(AuthBackend backend) {
    _backend = backend;
  }

  @visibleForTesting
  static void debugResetBackend() {
    _backend = const SupabaseAuthBackend();
  }

  /// Verifies [password] against the active session password when available.
  static bool verifyCurrentPassword(String password) {
    if (_currentPassword.isEmpty) return password.isNotEmpty;
    return password == _currentPassword;
  }

  /// Clears the local session password and signs out of Supabase Auth.
  static Future<void> resetSession() async {
    _currentPassword = '';
    await _backend.signOut();
  }

  /// Signs in with email and password via Supabase Auth.
  static Future<AuthResult> login({
    required String identifier,
    required String password,
  }) async {
    final trimmedId = identifier.trim();
    if (trimmedId.isEmpty || password.isEmpty) {
      return const AuthResult.failure(
        kind: AuthErrorKind.invalidCredentials,
        message: 'Enter your email and password.',
      );
    }

    final result = await _backend.signIn(email: trimmedId, password: password);
    if (result.success) {
      _currentPassword = password;
      // Recovery: make sure a profile row exists for this account even if it
      // predates the trigger or was created outside the normal flow.
      await _backend.ensureProfile();
    }
    return result;
  }

  /// Registers a new user in Supabase Auth. The `profiles` row is created by a
  /// database trigger; this method never inserts it directly, which avoids
  /// duplicate profiles and RLS failures when no session exists yet.
  static Future<AuthResult> signup({
    required String fullName,
    required String mobile,
    required String email,
    required String password,
  }) async {
    final result = await _backend.signUp(
      fullName: fullName,
      mobile: mobile,
      email: email,
      password: password,
    );
    if (result.success && !result.requiresEmailConfirmation) {
      _currentPassword = password;
    }
    return result;
  }

  /// Sends a password reset email via Supabase Auth.
  static Future<AuthResult> resetPassword({required String email}) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty) {
      return const AuthResult.failure(
        kind: AuthErrorKind.invalidEmail,
        message: 'Enter a valid email address.',
      );
    }
    return _backend.resetPassword(email: trimmed);
  }
}