import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/auth_debug_logger.dart';
import '../../../../services/supabase_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/profile_repository.dart';
import '../../data/user_profile.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(supabaseClientProvider));
});

final profileControllerProvider = StateNotifierProvider.autoDispose<
    ProfileController, AsyncValue<UserProfile?>>((ref) {
  // Watch the auth session so the profile only loads when a session exists
  // and automatically reloads when the session changes (e.g. re-login).
  final session = ref.watch(authSessionProvider).valueOrNull;
  final controller = ProfileController(ref.watch(profileRepositoryProvider));
  if (session != null) {
    AuthDebugLogger.log('profileController: session present, loading profile');
    controller.load();
  } else {
    AuthDebugLogger.log('profileController: no session, skipping profile load');
  }
  return controller;
});

class ProfileController extends StateNotifier<AsyncValue<UserProfile?>> {
  ProfileController(this._repository) : super(const AsyncLoading());

  final ProfileRepository _repository;

  Future<void> load() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_repository.getProfile);
  }

  Future<void> updateProfile({
    required String fullName,
    String? avatarUrl,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repository.updateProfile(
        fullName: fullName,
        avatarUrl: avatarUrl,
      ),
    );
  }

  Future<void> uploadAndSetAvatar({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final profile = state.value;
    if (profile == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final url = await _repository.uploadAvatar(bytes: bytes, fileName: fileName);
      return _repository.updateProfile(
        fullName: profile.fullName,
        avatarUrl: url,
      );
    });
  }
}
