import 'package:supabase_flutter/supabase_flutter.dart';

/// Shared Supabase access for the native HAMSAT application.
/// Keep this client configuration aligned with supabase/config.js on the web.
///
/// Only the project's public publishable key belongs in a client app.
/// Privileged operations must remain behind secured database functions.
abstract final class HamsatSupabase {
  static const projectUrl = 'https://httanutoeoowexejhiqc.supabase.co';
  static const publishableKey =
      'sb_publishable_XXjaOyedSM5K_iS3qJG_gw_mtdfFF8Q';

  static SupabaseClient get client => Supabase.instance.client;

  static User? get currentUser => client.auth.currentUser;

  static Session? get currentSession => client.auth.currentSession;

  static Stream<AuthState> get authChanges => client.auth.onAuthStateChange;
}
