import 'package:flutter_reference/core/auth/logto/auth_controller.dart';
import 'package:flutter_reference/core/auth/logto/auth_repository_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SignInController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> execute() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).signIn();
      await ref.read(authControllerProvider.notifier).refresh();
    });
  }
}

final signInControllerProvider = AsyncNotifierProvider.autoDispose<SignInController, void>(
  SignInController.new,
  retry: (_, _) => null,
);
