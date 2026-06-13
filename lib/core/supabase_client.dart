import 'package:supabase_flutter/supabase_flutter.dart';

/// Initializes Supabase with environment variables.
/// Call this once in main() before runApp().
Future<void> initSupabase({
  required String url,
  required String anonKey,
}) async {
  await Supabase.initialize(url: url, anonKey: anonKey);
}
