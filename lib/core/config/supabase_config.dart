import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Centralized Supabase environment configuration.
///
/// Reads `SUPABASE_URL` and `SUPABASE_ANON_KEY` from `.env` or `--dart-define`
/// without ever embedding service-role keys or secrets in Flutter code.
class SupabaseConfig {
  const SupabaseConfig._();

  static String get url {
    if (dotenv.isInitialized) {
      final envUrl = dotenv.env['SUPABASE_URL']?.trim();
      if (envUrl != null && envUrl.isNotEmpty) return envUrl;
    }
    return const String.fromEnvironment('SUPABASE_URL');
  }

  static String get publishableKey {
    if (dotenv.isInitialized) {
      final envPub = dotenv.env['SUPABASE_PUBLISHABLE_KEY']?.trim();
      if (envPub != null && envPub.isNotEmpty) return envPub;
      final envAnon = dotenv.env['SUPABASE_ANON_KEY']?.trim();
      if (envAnon != null && envAnon.isNotEmpty) return envAnon;
    }
    const definePub = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    if (definePub.isNotEmpty) return definePub;
    return const String.fromEnvironment('SUPABASE_ANON_KEY');
  }

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;
}
