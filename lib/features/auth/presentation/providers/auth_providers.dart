import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/utils/auth_debug_logger.dart';
import '../../../../services/supabase_service.dart';
import '../../data/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(supabaseClientProvider));
});

final authSessionProvider = StreamProvider<Session?>((ref) async* {
  final repository = ref.watch(authRepositoryProvider);
  AuthDebugLogger.log(
    'restore currentSession=${repository.currentSession == null ? 'null' : 'present'}',
  );
  yield repository.currentSession;
  await for (final state in repository.authStateChanges) {
    AuthDebugLogger.log(
      'auth event=${state.event.name} session=${state.session == null ? 'null' : 'present'}',
    );
    yield state.session;
  }
});

final authControllerProvider =
    StateNotifierProvider<AuthController, AsyncValue<void>>((ref) {
  return AuthController(ref.watch(authRepositoryProvider));
});

class AuthController extends StateNotifier<AsyncValue<void>> {
  AuthController(this._repository) : super(const AsyncData<void>(null));

  final AuthRepository _repository;

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading<void>();
    state = await AsyncValue.guard(
      () => _repository.signIn(email: email, password: password),
    );
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    state = const AsyncLoading<void>();
    state = await AsyncValue.guard(
      () => _repository.signUp(
        email: email,
        password: password,
        fullName: fullName,
      ),
    );
  }

  Future<void> sendPasswordReset(String email) async {
    state = const AsyncLoading<void>();
    state = await AsyncValue.guard(() => _repository.sendPasswordReset(email));
  }

  Future<void> signOut() async {
    state = const AsyncLoading<void>();
    state = await AsyncValue.guard(_repository.signOut);
  }
}
