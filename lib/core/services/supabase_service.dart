import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

/// Live backend connection status for UI indicators.
enum BackendConnectionStatus {
  connecting,
  connected,
  failed,
}

/// Result of a real Supabase connectivity check.
class SupabaseConnectivityResult {
  const SupabaseConnectivityResult({
    required this.initialized,
    required this.reachable,
    required this.authenticated,
    required this.message,
  });

  final bool initialized;
  final bool reachable;
  final bool authenticated;
  final String message;
}

/// Safe Supabase client wrapper with graceful offline/unconfigured fallback.
class SupabaseService {
  SupabaseService._();

  static final SupabaseService instance = SupabaseService._();

  bool _initialized = false;
  final ValueNotifier<BackendConnectionStatus> connectionStatus =
      ValueNotifier<BackendConnectionStatus>(BackendConnectionStatus.connecting);
  String? lastInitError;

  bool get isAvailable => _initialized && SupabaseConfig.isConfigured;

  SupabaseClient? get client {
    if (!isAvailable) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  String? get currentUserId => client?.auth.currentUser?.id;

  Future<bool> initialize({
    Duration timeout = const Duration(seconds: 5),
  }) async {
    debugPrint('[STARTUP] Supabase initialization started');
    if (!SupabaseConfig.isConfigured) {
      _initialized = false;
      lastInitError = 'Supabase URL or publishable key not configured.';
      connectionStatus.value = BackendConnectionStatus.failed;
      debugPrint('[STARTUP] Supabase skipped: $lastInitError');
      return false;
    }
    connectionStatus.value = BackendConnectionStatus.connecting;
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.publishableKey,
      ).timeout(timeout);
      _initialized = true;
      lastInitError = null;
      connectionStatus.value = BackendConnectionStatus.connected;
      debugPrint('[STARTUP] Supabase initialized');
      return true;
    } catch (e, st) {
      _initialized = false;
      lastInitError = e.toString();
      connectionStatus.value = BackendConnectionStatus.failed;
      debugPrint('[STARTUP] Supabase initialization failed: $e\n$st');
      return false;
    }
  }

  Future<Map<String, dynamic>?> invokeFunction(
    String functionName, {
    required Map<String, dynamic> body,
  }) async {
    final c = client;
    if (c == null || c.auth.currentSession == null) return null;
    try {
      final response = await c.functions.invoke(functionName, body: body);
      final data = response.data;
      if (data is Map<String, dynamic>) return data;
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> fetchUserTable(
    String table, {
    String orderBy = 'created_at',
    bool ascending = false,
  }) async {
    final c = client;
    final uid = currentUserId;
    if (c == null || uid == null) return const [];
    try {
      final rows = await c
          .from(table)
          .select()
          .eq('user_id', uid)
          .order(orderBy, ascending: ascending);
      return List<Map<String, dynamic>>.from(rows);
    } catch (_) {
      return const [];
    }
  }

  /// Performs a real connectivity check against the configured Supabase backend
  /// without mutating any data or requiring database tables to exist.
  Future<SupabaseConnectivityResult> checkConnectivity({
    Duration timeout = const Duration(seconds: 6),
  }) async {
    final c = client;
    if (c == null) {
      return const SupabaseConnectivityResult(
        initialized: false,
        reachable: false,
        authenticated: false,
        message: 'Supabase client is not initialized.',
      );
    }

    try {
      // Minimal auth settings/session check or lightweight REST health probe.
      await c.auth.refreshSession().timeout(timeout);
      return const SupabaseConnectivityResult(
        initialized: true,
        reachable: true,
        authenticated: true,
        message: 'Connected to Supabase with an active authenticated session.',
      );
    } on AuthException catch (e) {
      // An AuthException (e.g., AuthSessionMissingException) proves the client
      // is initialized; if it's a local missing-session error, we still probe
      // the REST endpoint to verify network reachability.
      try {
        await c.from('profiles').select('id').limit(1).timeout(timeout);
        return const SupabaseConnectivityResult(
          initialized: true,
          reachable: true,
          authenticated: false,
          message: 'Supabase endpoint reachable (unauthenticated session).',
        );
      } on PostgrestException catch (pg) {
        return SupabaseConnectivityResult(
          initialized: true,
          reachable: true,
          authenticated: false,
          message:
              'Supabase reachable; database responded (${pg.code ?? pg.message}).',
        );
      } catch (err) {
        return SupabaseConnectivityResult(
          initialized: true,
          reachable: false,
          authenticated: false,
          message: 'Supabase unreachable: ${e.message} / $err',
        );
      }
    } on TimeoutException {
      return const SupabaseConnectivityResult(
        initialized: true,
        reachable: false,
        authenticated: false,
        message: 'Connection to Supabase timed out.',
      );
    } catch (e) {
      return SupabaseConnectivityResult(
        initialized: true,
        reachable: false,
        authenticated: false,
        message: 'Supabase connectivity check failed: $e',
      );
    }
  }
}
