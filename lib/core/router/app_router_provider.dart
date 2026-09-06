import 'package:flutter_reference/core/router/app_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final appRouterProvider = Provider<AppRouter>(
  (ref) => AppRouter(
    // brick:auth
    ref,
    // brick:end
  ),
);