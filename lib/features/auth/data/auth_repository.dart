import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/sanitizers/input_sanitizer.dart';
import '../../../core/utils/auth_debug_logger.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/validators/auth_validators.dart';

class AuthRepository {
  const AuthRepository(this._client);

  final SupabaseClient _client;

  User? get currentUser => _client.auth.currentUser;
  Session? get currentSession => _client.auth.currentSession;
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    try {
      AuthDebugLogger.log('signIn start');
      await _client.auth.signInWithPassword(
        email: AuthValidators.normalizeEmail(email),
        password: password,
      );
      AuthDebugLogger.logSession(_client, 'signIn complete');
      if (_client.auth.currentUser == null || _client.auth.currentSession == null) {
        throw AppFailure.authRequired;
      }
    } on AuthException catch (error) {
      if (error.statusCode == '429') {
        throw AppFailure.authRateLimit;
      } else if (error.statusCode == '401') {
        throw AppFailure.sessionExpired;
      }
      throw AppFailure.login;
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw AppFailure.login;
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      AuthDebugLogger.log('signUp start');
      await _client.auth.signUp(
        email: AuthValidators.normalizeEmail(email),
        password: password,
        data: {
          'full_name': InputSanitizer.sanitize(fullName),
        },
      );
      AuthDebugLogger.logSession(_client, 'signUp complete');
      if (_client.auth.currentSession != null) {
        await _client.auth.signOut();
        AuthDebugLogger.log('signUp created session; signed out for verification flow');
      }
    } on AuthException catch (error) {
      if (error.statusCode == '429') {
        throw AppFailure.authRateLimit;
      } else if (error.statusCode == '401') {
        throw AppFailure.sessionExpired;
      }
      throw AppFailure.signup;
    } catch (_) {
      throw AppFailure.signup;
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      AuthDebugLogger.log('password reset start');
      await _client.auth.resetPasswordForEmail(AuthValidators.normalizeEmail(email));
    } on AuthException catch (error) {
      if (error.statusCode == '429') {
        throw AppFailure.authRateLimit;
      }
      throw AppFailure.login;
    } catch (_) {
      throw AppFailure.login;
    }
  }

  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
      AuthDebugLogger.log('signOut complete');
    } catch (_) {
      throw AppFailure.generic;
    }
  }
}
