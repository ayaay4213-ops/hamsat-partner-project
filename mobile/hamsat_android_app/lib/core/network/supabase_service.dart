import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';

/// Single shared Supabase client for all native HAMSAT features.
///
/// This deliberately reuses the current project and does not change its
/// schema, Auth settings, RLS, Storage buckets, or Realtime configuration.
abstract final class HamsatSupabase {
  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  static SupabaseClient get client {
    if (!_initialized) {
      throw StateError(
        'Supabase is not initialized. Provide the HAMSAT build-time '
        'SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY values first.',
      );
    }
    return Supabase.instance.client;
  }

  static Future<void> initialize() async {
    if (_initialized) return;
    if (!HamsatSupabaseConfig.isConfigured) {
      throw StateError(
        'Missing or invalid Supabase client configuration. '
        'Pass SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY using --dart-define.',
      );
    }

    await Supabase.initialize(
      url: HamsatSupabaseConfig.url,
      publishableKey: HamsatSupabaseConfig.publishableKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );
    _initialized = true;
  }
}
