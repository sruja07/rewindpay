import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

/// Safe Supabase client wrapper with graceful offline/unconfigured fallback.
class SupabaseService {
  SupabaseService._();

  static final SupabaseService instance = SupabaseService._();

  bool _initialized = false;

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

  Future<bool> initialize() async {
    if (!SupabaseConfig.isConfigured) {
      _initialized = false;
      return false;
    }
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.publishableKey,
      );
      _initialized = true;
      return true;
    } catch (_) {
      _initialized = false;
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
}
