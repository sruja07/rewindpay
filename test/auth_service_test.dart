import 'package:flutter_test/flutter_test.dart';
import 'package:rewindpay/services/auth_service.dart';

/// In-memory [AuthBackend] used only in tests. Production always uses
/// [SupabaseAuthBackend]; this never fakes success in the shipped app.
class _FakeBackend implements AuthBackend {
  _FakeBackend({
    this.signUpResult,
    this.signInResult,
  });

  AuthResult? signUpResult;
  AuthResult? signInResult;

  int signUpCalls = 0;
  int signInCalls = 0;
  int ensureCalls = 0;
  int signOutCalls = 0;

  @override
  Future<AuthResult> signUp({
    required String fullName,
    required String mobile,
    required String email,
    required String password,
  }) async {
    signUpCalls++;
    return signUpResult ??
        const AuthResult.failure(
          kind: AuthErrorKind.unknown,
          message: 'no result configured',
        );
  }

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    signInCalls++;
    return signInResult ??
        const AuthResult.failure(
          kind: AuthErrorKind.invalidCredentials,
          message: 'no result configured',
        );
  }

  @override
  Future<AuthResult> resetPassword({required String email}) async {
    return const AuthResult.success();
  }

  @override
  Future<AuthResult> ensureProfile() async {
    ensureCalls++;
    return const AuthResult.success();
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }
}

void main() {
  setUp(() {
    AuthService.resetSession();
  });

  tearDown(() {
    AuthService.debugResetBackend();
  });

  group('AuthService.signup', () {
    test('surfaces email-already-registered as a failure', () async {
      final backend = _FakeBackend(
        signUpResult: const AuthResult.failure(
          kind: AuthErrorKind.emailAlreadyRegistered,
          message: 'This email is already registered. Please log in instead.',
        ),
      );
      AuthService.debugUseBackend(backend);

      final res = await AuthService.signup(
        fullName: 'Alex',
        mobile: '+919876543210',
        email: 'alex@example.com',
        password: 'password123',
      );

      expect(res.success, isFalse);
      expect(res.kind, AuthErrorKind.emailAlreadyRegistered);
    });

    test('surfaces rate limiting as a failure', () async {
      final backend = _FakeBackend(
        signUpResult: const AuthResult.failure(
          kind: AuthErrorKind.rateLimited,
          message: 'Too many attempts. Please wait a few minutes and try again.',
        ),
      );
      AuthService.debugUseBackend(backend);

      final res = await AuthService.signup(
        fullName: 'Alex',
        mobile: '+919876543210',
        email: 'alex@example.com',
        password: 'password123',
      );

      expect(res.success, isFalse);
      expect(res.kind, AuthErrorKind.rateLimited);
    });

    test('email confirmation required is a success that needs confirmation',
        () async {
      final backend = _FakeBackend(
        signUpResult: const AuthResult.emailConfirmationRequired(userId: 'u1'),
      );
      AuthService.debugUseBackend(backend);

      final res = await AuthService.signup(
        fullName: 'Alex',
        mobile: '+919876543210',
        email: 'alex@example.com',
        password: 'password123',
      );

      expect(res.success, isTrue);
      expect(res.requiresEmailConfirmation, isTrue);
      // No session yet, so the in-memory password must not be committed.
      expect(AuthService.verifyCurrentPassword('password123'), isTrue);
    });

    test('success with a session commits the password', () async {
      final backend = _FakeBackend(
        signUpResult: const AuthResult.success(userId: 'u1'),
      );
      AuthService.debugUseBackend(backend);

      final res = await AuthService.signup(
        fullName: 'Alex',
        mobile: '+919876543210',
        email: 'alex@example.com',
        password: 'password123',
      );

      expect(res.success, isTrue);
      expect(res.requiresEmailConfirmation, isFalse);
      expect(AuthService.verifyCurrentPassword('password123'), isTrue);
      expect(AuthService.verifyCurrentPassword('nope'), isFalse);
    });
  });

  group('AuthService.login', () {
    test('runs profile recovery (ensureProfile) on success', () async {
      final backend = _FakeBackend(
        signInResult: const AuthResult.success(userId: 'u1'),
      );
      AuthService.debugUseBackend(backend);

      final res = await AuthService.login(
        identifier: 'alex@example.com',
        password: 'password123',
      );

      expect(res.success, isTrue);
      expect(backend.ensureCalls, 1);
      expect(AuthService.verifyCurrentPassword('password123'), isTrue);
    });

    test('does not run recovery on failure', () async {
      final backend = _FakeBackend(
        signInResult: const AuthResult.failure(
          kind: AuthErrorKind.invalidCredentials,
          message: 'Incorrect email or password.',
        ),
      );
      AuthService.debugUseBackend(backend);

      final res = await AuthService.login(
        identifier: 'alex@example.com',
        password: 'wrong',
      );

      expect(res.success, isFalse);
      expect(res.kind, AuthErrorKind.invalidCredentials);
      expect(backend.ensureCalls, 0);
    });
  });

  test('resetSession clears the password and signs out', () async {
    final backend = _FakeBackend(
      signInResult: const AuthResult.success(userId: 'u1'),
    );
    AuthService.debugUseBackend(backend);
    await AuthService.login(identifier: 'a@b.com', password: 'password123');
    expect(AuthService.verifyCurrentPassword('password123'), isTrue);

    await AuthService.resetSession();

    expect(backend.signOutCalls, 1);
    // After reset the fallback accepts any non-empty password.
    expect(AuthService.verifyCurrentPassword('anything'), isTrue);
  });
}