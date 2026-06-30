import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthDebugLogger {
  const AuthDebugLogger._();

  static void logSession(SupabaseClient client, String label) {
    if (!kDebugMode) return;
    final user = client.auth.currentUser;
    final session = client.auth.currentSession;
    debugPrint(
      '[Auth] $label user=${user?.id ?? 'null'} '
      'session=${session == null ? 'null' : 'present'}',
    );
  }

  static void log(String message) {
    if (!kDebugMode) return;
    debugPrint('[Auth] $message');
  }

  /// Logs an error with context, extracting status codes from Supabase
  /// exceptions so 401/403 failures are visible in the debug console.
  static void logError(String context, Object error, [StackTrace? stack]) {
    if (!kDebugMode) return;
    String detail;
    if (error is PostgrestException) {
      detail = 'PostgrestException status=${error.code} message=${error.message}';
    } else if (error is AuthException) {
      detail = 'AuthException status=${error.statusCode} message=${error.message}';
    } else {
      detail = '${error.runtimeType}: $error';
    }
    debugPrint('[Auth] ERROR $context: $detail');
    if (stack != null) {
      debugPrint('[Auth] stackTrace: $stack');
    }
  }
}
