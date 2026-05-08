import 'package:auto_route/auto_route.dart';
import 'package:flutter_reference/core/auth/logto/auth_controller.dart';
import 'package:flutter_reference/core/logging/talker.dart';
import 'package:flutter_reference/core/router/app_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthGuard extends AutoRouteGuard {
  AuthGuard(this._ref);

  final Ref _ref;

  @override
  Future<void> onNavigation(NavigationResolver resolver, StackRouter router) async {
    final signedIn = await _ref.read(authControllerProvider.future).catchError((_) => false);
    talker.debug("[AuthGuard]: Signed in state is $signedIn");

    if (signedIn) {
      resolver.next();
      return;
    }
    resolver.redirectUntil(
      SignInRoute(
        onSuccess: (success) {
          talker.debug("Was a success, resolving");
          resolver.next(success);
        },
      ),
    );
  }
}
