import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const String url = 'https://wkvpxtyptegtnkqzydyd.supabase.co';
  static const String publishableKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6IndrdnB4dHlwdGVndG5rcXp5ZHlkIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODA5MDMzNjMsImV4cCI6MjA5NjQ3OTM2M30._Xmf42QJXIsC2e77VSyTaal6nn-29TCOy8rsu1SuGvg';

  static SupabaseClient get client => Supabase.instance.client;

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: url,
      publishableKey: publishableKey,
    );
  }
}
