import 'package:flutter_reference/core/auth/logto/auth_repository_provider.dart';
import 'package:flutter_reference/core/auth/logto/current_user_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final authControllerProvider = AsyncNotifierProvider<AuthController, bool>(AuthController.new);

class AuthController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.read(authRepositoryProvider).isSignedIn();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(authRepositoryProvider).isSignedIn());
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = const AsyncData(false);
    ref.invalidate(currentUserProvider);
  }

  void evict() {
    state = const AsyncData(false);
    ref.invalidate(currentUserProvider);
  }
}
