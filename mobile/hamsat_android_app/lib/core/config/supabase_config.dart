/// Public client configuration for the existing HAMSAT Supabase project.
///
/// Supply values at build time with:
/// --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...
/// The publishable/anon key is intended for client apps; database access must
/// remain protected by the existing Supabase RLS policies. Never add a
/// service_role key or LiveKit API secret here.
abstract final class HamsatSupabaseConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static bool get isConfigured =>
      url.startsWith('https://') &&
      url.endsWith('.supabase.co') &&
      publishableKey.isNotEmpty &&
      !publishableKey.contains('YOUR_');
}
