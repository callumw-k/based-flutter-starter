import 'package:flutter_reference/core/auth/logto/auth_repository.dart';
import 'package:flutter_reference/core/env/env.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logto_dart_sdk/logto_dart_sdk.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = LogtoClient(
    config: const LogtoConfig(
      endpoint: Env.logtoEndpoint,
      appId: Env.logtoAppId,
    ),
  );
  return AuthRepository(client);
});
