import 'package:flutter_reference/core/auth/logto/auth_controller.dart';
import 'package:flutter_reference/core/auth/logto/auth_repository_provider.dart';
import 'package:flutter_reference/core/auth/logto/user.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final currentUserProvider = FutureProvider<User?>((ref) async {
  final signedIn = await ref.watch(authControllerProvider.future);
  if (!signedIn) return null;
  return ref.read(authRepositoryProvider).currentUser();
});
