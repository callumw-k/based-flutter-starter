import 'package:auto_route/auto_route.dart';
// brick:auth
import 'package:flutter/foundation.dart';
// brick:end
// brick:auth
import 'package:flutter_reference/core/auth/logto/auth_guard.dart';
import 'package:flutter_reference/core/auth/logto/screens/sign_in_screen.dart';
// brick:end
import 'package:flutter_reference/core/logging/log_viewer_screen.dart';
import 'package:flutter_reference/features/example/presentation/screens/example_list_screen.dart';
// brick:auth
import 'package:flutter_riverpod/flutter_riverpod.dart';
// brick:end

part 'app_router.gr.dart';

@AutoRouterConfig()
class AppRouter extends RootStackRouter {
  // brick:auth
  AppRouter(this._ref);

  final Ref _ref;

  late final _authGuard = AuthGuard(_ref);
  // brick:end

  @override
  RouteType get defaultRouteType => const RouteType.adaptive();

  @override
  List<AutoRoute> get routes => [
    AutoRoute(
      page: ExampleListRoute.page,
      initial: true,
      // brick:auth
      guards: [_authGuard],
      // brick:end
    ),
    // brick:auth
    AutoRoute(page: SignInRoute.page),
    // brick:end
    AutoRoute(page: LogViewerRoute.page),
  ];
}
