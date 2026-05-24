import 'package:supabase_flutter/supabase_flutter.dart';

class AnalyticsService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  /// Logs a user action to the 'user_activity' table.
  /// Only logs if a user is currently signed in.
  static Future<void> logAction(String actionType, {String? details}) async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      // Don't log if user is not signed in
      return;
    }

    try {
      await _supabase.from('user_activity').insert({
        'user_id': user.id,
        'action_type': actionType,
        'details': details,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      // Silently fail or log to a crash reporting service
      print('Error logging action: $e');
    }
  }
}
