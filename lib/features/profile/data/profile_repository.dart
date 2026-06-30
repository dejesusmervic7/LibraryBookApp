import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/sanitizers/input_sanitizer.dart';
import '../../../core/utils/app_failure.dart';
import '../../../core/utils/auth_debug_logger.dart';
import '../../../core/validators/auth_validators.dart';
import 'user_profile.dart';

class ProfileRepository {
  const ProfileRepository(this._client);

  final SupabaseClient _client;

  Future<UserProfile> getProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      AuthDebugLogger.log('profile getProfile aborted – no currentUser');
      throw AppFailure.authRequired;
    }
    AuthDebugLogger.log('profile getProfile start user=${user.id}');
    try {
      final rows = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .limit(1);
      if (rows.isNotEmpty) {
        AuthDebugLogger.log('profile getProfile success');
        return UserProfile.fromJson(Map<String, dynamic>.from(rows.first));
      }
      AuthDebugLogger.log('profile getProfile – row missing, creating');
      return await _createMissingProfile();
    } catch (error, stack) {
      AuthDebugLogger.logError('profile getProfile db failed, falling back to auth metadata', error, stack);
      
      // Fallback: construct UserProfile from auth metadata
      final email = AuthValidators.normalizeEmail(user.email ?? '');
      final metadataName = user.userMetadata?['full_name'] as String?;
      final metadataAvatar = user.userMetadata?['avatar_url'] as String?;
      final fallbackName = metadataName ?? (email.contains('@') ? email.split('@').first : 'Library User');
      
      return UserProfile(
        id: user.id,
        email: email,
        fullName: fallbackName,
        avatarUrl: metadataAvatar,
        createdAt: DateTime.tryParse(user.createdAt) ?? DateTime.now(),
      );
    }
  }

  Future<UserProfile> _createMissingProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) throw AppFailure.authRequired;
    final email = AuthValidators.normalizeEmail(user.email ?? '');
    final metadataName = user.userMetadata?['full_name'] as String?;
    final fallbackName = metadataName ?? (email.contains('@') ? email.split('@').first : 'Library User');
    try {
      final response = await _client
          .from('profiles')
          .upsert({
            'id': user.id,
            'email': email,
            'full_name': InputSanitizer.sanitize(fallbackName),
          })
          .select()
          .single();
      AuthDebugLogger.log('profile _createMissingProfile success');
      return UserProfile.fromJson(Map<String, dynamic>.from(response));
    } catch (error, stack) {
      AuthDebugLogger.logError('profile _createMissingProfile db failed, using auth fallback', error, stack);
      return UserProfile(
        id: user.id,
        email: email,
        fullName: fallbackName,
        createdAt: DateTime.tryParse(user.createdAt) ?? DateTime.now(),
      );
    }
  }

  Future<UserProfile> updateProfile({
    required String fullName,
    String? avatarUrl,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      AuthDebugLogger.log('profile updateProfile aborted – no currentUser');
      throw AppFailure.authRequired;
    }
    final sanitizedName = InputSanitizer.sanitize(fullName);
    final sanitizedAvatar =
        avatarUrl == null ? null : InputSanitizer.sanitize(avatarUrl);

    // Update auth metadata first for sync
    try {
      await _client.auth.updateUser(
        UserAttributes(
          data: {
            'full_name': sanitizedName,
            if (sanitizedAvatar != null) 'avatar_url': sanitizedAvatar,
          },
        ),
      );
    } catch (e) {
      AuthDebugLogger.log('profile updateProfile – auth metadata update failed: $e');
    }

    try {
      final response = await _client
          .from('profiles')
          .upsert({
            'id': user.id,
            'email': AuthValidators.normalizeEmail(user.email ?? ''),
            'full_name': sanitizedName,
            'avatar_url': sanitizedAvatar,
          })
          .select()
          .single();
      AuthDebugLogger.log('profile updateProfile success');
      return UserProfile.fromJson(Map<String, dynamic>.from(response));
    } catch (error, stack) {
      AuthDebugLogger.logError('profile updateProfile db failed, returning auth metadata profile', error, stack);
      return UserProfile(
        id: user.id,
        email: AuthValidators.normalizeEmail(user.email ?? ''),
        fullName: sanitizedName,
        avatarUrl: sanitizedAvatar,
        createdAt: DateTime.tryParse(user.createdAt) ?? DateTime.now(),
      );
    }
  }

  Future<String> uploadAvatar({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      AuthDebugLogger.log('profile uploadAvatar aborted – no currentUser');
      throw AppFailure.authRequired;
    }
    try {
      final cleanName = InputSanitizer.sanitize(fileName)
          .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final path = '${user.id}/$cleanName';
      await _client.storage.from('avatars').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(upsert: true),
          );
      AuthDebugLogger.log('profile uploadAvatar success');
      // getPublicUrl may return different shapes depending on SDK version.
      final dynamic public = _client.storage.from('avatars').getPublicUrl(path);
      if (public is String) return public;
      try {
        if (public is Map && public.containsKey('publicUrl')) {
          return public['publicUrl'] as String;
        }
      } catch (_) {
        // fallthrough to string conversion
      }
      return public.toString();
    } catch (error, stack) {
      final msg = error.toString();
      if (msg.toLowerCase().contains('bucket not found')) {
        AuthDebugLogger.logError(
            'profile uploadAvatar - storage bucket "avatars" not found. Run the supabase migration to create the bucket.',
            error,
            stack);
        // Re-throw a profile failure; migration or server-side action is required.
        throw AppFailure.profile;
      }
      AuthDebugLogger.logError('profile uploadAvatar', error, stack);
      if (AppFailure.isAuthError(error)) throw AppFailure.sessionExpired;
      throw AppFailure.profile;
    }
  }

  String currentEmail() {
    return AuthValidators.normalizeEmail(_client.auth.currentUser?.email ?? '');
  }
}
