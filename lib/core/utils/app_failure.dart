import 'package:supabase_flutter/supabase_flutter.dart';

class AppFailure implements Exception {
  const AppFailure(this.message);

  final String message;

  static const generic = AppFailure('Something went wrong.');
  static const authRequired = AppFailure('Authentication required.');
  static const sessionExpired = AppFailure('Your session has expired.');
  static const login = AppFailure('Login failed. Please try again.');
  static const signup = AppFailure('Sign up failed. Please try again.');
  static const authRateLimit =
      AppFailure('Too many attempts. Please wait a minute and try again.');
  static const profile = AppFailure('Profile update failed.');
  static const profileLoad = AppFailure('Unable to load profile.');
  static const save = AppFailure('Unable to save task.');
  static const load = AppFailure('Unable to load tasks.');
  static const delete = AppFailure('Unable to delete task.');

  /// Returns `true` when [error] is a Supabase 401 or 403 response,
  /// which means the user's session is missing or expired.
  static bool isAuthError(Object error) {
    if (error is PostgrestException) {
      final code = error.code;
      return code == '401' || code == '403' || code == '42501';
    }
    if (error is AuthException) {
      final code = error.statusCode;
      return code == '401' || code == '403';
    }
    return false;
  }

  @override
  String toString() => message;
}
