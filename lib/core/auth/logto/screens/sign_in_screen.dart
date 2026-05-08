import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_reference/core/auth/logto/sign_in_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@RoutePage()
class SignInScreen extends ConsumerWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(signInControllerProvider);

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton(
              onPressed: state.isLoading ? null : () => ref.read(signInControllerProvider.notifier).execute(),
              child: state.isLoading
                  ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Sign in with Logto'),
            ),
            if (state.hasError && !state.isLoading)
              Padding(padding: const EdgeInsets.only(top: 16), child: Text('Sign in failed: ${state.error}')),
          ],
        ),
      ),
    );
  }
}
