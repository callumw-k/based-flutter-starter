import 'package:auto_route/auto_route.dart';
import 'package:flutter_reference/core/logging/log_viewer_screen.dart';
import 'package:flutter_reference/features/example/presentation/screens/example_list_screen.dart';

part 'app_router.gr.dart';

@AutoRouterConfig()
class AppRouter extends RootStackRouter {
  @override
  RouteType get defaultRouteType => const RouteType.adaptive();

  @override
  List<AutoRoute> get routes => [
    AutoRoute(page: ExampleListRoute.page, initial: true),
    AutoRoute(page: LogViewerRoute.page),
  ];
}