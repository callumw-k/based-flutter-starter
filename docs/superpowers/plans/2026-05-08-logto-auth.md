# Logto Auth Slice Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship the first concrete auth implementation for the brick — a self-contained `lib/core/auth/logto/` integrating Logto via `logto_dart_sdk`. Covers cold-start session resolution, sign-in/out, route protection, return-to-original-route, and 401-token-revocation handling.

**Architecture:** Splash overlay via `MaterialApp.router(builder:)` on `AuthInitialising`. `AuthGuard` awaits state resolution, pushes `SignInRoute` over held navigation when unauthed, re-evaluates after dismissal. State machinery split into `AuthRepository` (SDK wrapper), `AuthController` (durable session, `Notifier<AuthState>`), and `SignInController` (operation state, auto-dispose `AsyncNotifier<void>`). 401 interceptor attaches Logto access tokens, attempts one refresh-and-retry on 401, evicts on refresh failure.

**Tech Stack:** Flutter 3.36+, Dart 3.11+, Riverpod 3 (hand-written providers), `logto_dart_sdk ^3.0.0`, `auto_route ^11.x`, `dio ^5.x`, freezed, drift (existing).

**Spec:** `docs/superpowers/specs/2026-05-08-logto-auth-design.md`

**House rule:** Plan does not run `git commit`. Each task ends with a suggested commit message — apply manually when you're ready.

---

## Task 1: Add `logto_dart_sdk` dependency

**Files:**
- Modify: `pubspec.yaml`

- [ ] **Step 1: Add the dependency**

In `pubspec.yaml`, under `dependencies:`, add:

```yaml
  logto_dart_sdk: ^3.0.0
```

Place it alphabetically between existing entries (e.g. after `json_annotation`).

- [ ] **Step 2: Fetch packages**

Run: `flutter pub get`
Expected: package resolved, no error. `pubspec.lock` updates.

- [ ] **Step 3: Suggested commit**

```
chore(deps): add logto_dart_sdk

Initial pull for the Logto auth slice.
```

---

## Task 2: Add Logto env constants

**Files:**
- Modify: `lib/core/env/env.dart`

- [ ] **Step 1: Add constants**

Replace the file body to look like:

```dart
class Env {
  const Env._();

  static const String apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  // Logto auth
  static const String logtoEndpoint = String.fromEnvironment('LOGTO_ENDPOINT');
  static const String logtoAppId = String.fromEnvironment('LOGTO_APP_ID');
  static const String authRedirectUri = String.fromEnvironment(
    'AUTH_REDIRECT_URI',
    defaultValue: 'io.logto://callback',
  );
  static const String authPostSignOutUri = String.fromEnvironment(
    'AUTH_POST_SIGN_OUT_URI',
    defaultValue: 'io.logto://home',
  );
  static const String apiResource = String.fromEnvironment('API_RESOURCE');
}
```

- [ ] **Step 2: Verify**

Run: `dart analyze lib/core/env/env.dart`
Expected: no issues.

- [ ] **Step 3: Suggested commit**

```
feat(env): add Logto endpoint, app id, redirect URIs, api resource

Compile-time constants for the upcoming Logto auth slice.
```

---

## Task 3: Create `User` freezed model

**Files:**
- Create: `lib/core/auth/logto/user.dart`

- [ ] **Step 1: Create the file**

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'user.freezed.dart';

@freezed
abstract class User with _$User {
  const factory User({
    required String id,
    required String? email,
    required String? name,
    required String? picture,
  }) = _User;
}
```

`id` is the OIDC `sub` claim; everything else nullable because Logto allows username/phone-only sign-in without email.

- [ ] **Step 2: Run build_runner to generate `user.freezed.dart`**

Run: `dart run build_runner build --delete-conflicting-outputs`
Expected: `lib/core/auth/logto/user.freezed.dart` is generated. No errors.

- [ ] **Step 3: Suggested commit**

```
feat(auth/logto): add User freezed model

Domain user mapped from Logto's OpenIdClaims. Email/name/picture are
nullable since Logto allows non-email-based sign-in.
```

---

## Task 4: Create sealed `AuthState`

**Files:**
- Create: `lib/core/auth/logto/auth_state.dart`

- [ ] **Step 1: Create the file**

```dart
import 'package:flutter_reference/core/auth/logto/user.dart';

sealed class AuthState {
  const AuthState();
}

final class AuthInitialising extends AuthState {
  const AuthInitialising();
}

final class Unauthenticated extends AuthState {
  const Unauthenticated();
}

final class Authenticated extends AuthState {
  const Authenticated(this.user);
  final User user;
}
```

Manual sealed hierarchy (not freezed) — same convention as `ApiException`. Three variants only; failed init falls through to `Unauthenticated` (scope C).

- [ ] **Step 2: Verify**

Run: `dart analyze lib/core/auth/logto/auth_state.dart`
Expected: no issues.

- [ ] **Step 3: Suggested commit**

```
feat(auth/logto): add sealed AuthState

Three variants — AuthInitialising, Unauthenticated, Authenticated(User).
No error variant by design (scope C); init failures fall through to
Unauthenticated as the safer default.
```

---

## Task 5: Create `AuthRepository` + provider

**Files:**
- Create: `lib/core/auth/logto/auth_repository.dart`
- Create: `lib/core/auth/logto/auth_repository_provider.dart`

- [ ] **Step 1: Create `auth_repository.dart`**

```dart
import 'package:flutter_reference/core/auth/logto/user.dart';
import 'package:flutter_reference/core/env/env.dart';
import 'package:logto_dart_sdk/logto_dart_sdk.dart';

class AuthRepository {
  AuthRepository(this._client);
  final LogtoClient _client;

  Future<User?> currentUser() async {
    if (!await _client.isAuthenticated) return null;
    final claims = await _client.idTokenClaims;
    return claims == null
        ? null
        : User(
            id: claims.sub,
            email: claims.email,
            name: claims.name,
            picture: claims.picture,
          );
  }

  Future<void> signIn() => _client.signIn(Env.authRedirectUri);

  Future<void> signOut() => _client.signOut(Env.authPostSignOutUri);

  Future<String?> backendToken() async {
    final token = await _client.getAccessToken(resource: Env.apiResource);
    return token?.token;
  }
}
```

Pure Dart — no Riverpod imports.

- [ ] **Step 2: Create `auth_repository_provider.dart`**

```dart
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
```

Keep-alive infrastructure singleton.

- [ ] **Step 3: Verify**

Run: `dart analyze lib/core/auth/logto/`
Expected: no issues. (If `OpenIdClaims.email`/`name`/`picture` field names differ in your installed version of `logto_dart_sdk`, fix the mapping per the SDK's actual claim accessors — the shape we want is `id`/`email`/`name`/`picture`.)

- [ ] **Step 4: Suggested commit**

```
feat(auth/logto): add AuthRepository wrapping LogtoClient

Four methods cover everything else needs from Logto: currentUser,
signIn, signOut, backendToken (Logto access token for API resource).
```

---

## Task 6: Create `AuthController` + provider

**Files:**
- Create: `lib/core/auth/logto/auth_controller.dart`

- [ ] **Step 1: Create the file**

```dart
import 'package:flutter_reference/core/auth/logto/auth_repository_provider.dart';
import 'package:flutter_reference/core/auth/logto/auth_state.dart';
import 'package:flutter_reference/core/logging/talker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    _initialise();
    return const AuthInitialising();
  }

  Future<void> _initialise() async => state = await _resolve();
  Future<void> refresh() async => state = await _resolve();

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = const Unauthenticated();
  }

  /// Called by the 401 interceptor when token refresh has definitively failed.
  void evict() => state = const Unauthenticated();

  Future<AuthState> _resolve() async {
    try {
      final user = await ref.read(authRepositoryProvider).currentUser();
      return user == null ? const Unauthenticated() : Authenticated(user);
    } catch (e, st) {
      talker.error('Failed to resolve auth state', e, st);
      return const Unauthenticated();
    }
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
```

Provider declaration kept in the same file as the Notifier — this matches the `exampleSyncProvider` pattern (provider next to its notifier when both are short). If you prefer a separate `auth_controller_provider.dart`, split it; both are acceptable.

- [ ] **Step 2: Verify**

Run: `dart analyze lib/core/auth/logto/`
Expected: no issues.

- [ ] **Step 3: Suggested commit**

```
feat(auth/logto): add AuthController + provider

Notifier<AuthState> with _initialise on build, refresh, signOut, evict.
Errors during init fall through to Unauthenticated and log to talker.
```

---

## Task 7: Create `SignInController` + provider

**Files:**
- Create: `lib/core/auth/logto/sign_in_controller.dart`

- [ ] **Step 1: Create the file**

```dart
import 'package:flutter_reference/core/auth/logto/auth_controller.dart';
import 'package:flutter_reference/core/auth/logto/auth_repository_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SignInController extends AutoDisposeAsyncNotifier<void> {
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

final signInControllerProvider =
    AsyncNotifierProvider.autoDispose<SignInController, void>(
  SignInController.new,
  retry: (_, _) => null,
);
```

`AutoDispose` because operation state is screen-local. `retry: null` because sign-in is one-shot user-driven — Riverpod's default exponential backoff would silently re-attempt the browser flow.

- [ ] **Step 2: Verify**

Run: `dart analyze lib/core/auth/logto/`
Expected: no issues.

- [ ] **Step 3: Suggested commit**

```
feat(auth/logto): add SignInController + provider

AutoDispose AsyncNotifier<void> for the sign-in operation. Calls
repo.signIn() then refreshes durable AuthState. retry disabled
because sign-in is one-shot user-driven.
```

---

## Task 8: Create `SplashScreen`

**Files:**
- Create: `lib/core/auth/logto/screens/splash_screen.dart`

- [ ] **Step 1: Create the file**

```dart
import 'package:flutter/material.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
```

Plain widget, not a route. Minimal — consumers customise.

- [ ] **Step 2: Verify**

Run: `dart analyze lib/core/auth/logto/screens/splash_screen.dart`
Expected: no issues.

- [ ] **Step 3: Suggested commit**

```
feat(auth/logto): add minimal SplashScreen widget

Plain centred CircularProgressIndicator. Used by the app-level
overlay during AuthInitialising.
```

---

## Task 9: Create `SignInScreen`

**Files:**
- Create: `lib/core/auth/logto/screens/sign_in_screen.dart`

- [ ] **Step 1: Create the file**

```dart
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_reference/core/auth/logto/sign_in_controller.dart';
import 'package:flutter_reference/core/router/app_router.gr.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@RoutePage()
class SignInScreen extends ConsumerWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(signInControllerProvider);

    ref.listen(signInControllerProvider, (prev, next) async {
      if (next is! AsyncData || prev is! AsyncLoading) return;
      final router = context.router;
      final popped = await router.maybePop();
      if (!popped && context.mounted) {
        router.replaceAll([const ExampleListRoute()]);
      }
    });

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton(
              onPressed: state.isLoading
                  ? null
                  : () => ref.read(signInControllerProvider.notifier).execute(),
              child: state.isLoading
                  ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Sign in with Logto'),
            ),
            if (state.hasError && !state.isLoading)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text('Sign in failed: ${state.error}'),
              ),
          ],
        ),
      ),
    );
  }
}
```

The `maybePop`-then-`replaceAll` fallback covers both flows: pushed-by-guard (cold-start, deep-link) → pop returns to held nav; standalone-after-sign-out → pop fails, replace with home.

The `app_router.dart` import for `ExampleListRoute` will work after Task 12 regenerates the router. Until then, the analyzer will flag `ExampleListRoute` as undefined — expected.

- [ ] **Step 2: Suggested commit**

```
feat(auth/logto): add SignInScreen

@RoutePage()-annotated widget with single Logto sign-in button. On
success, pop back to held navigation if guard pushed us, otherwise
replaceAll to ExampleListRoute (post-sign-out flow).
```

---

## Task 10: Create `AuthGuard`

**Files:**
- Create: `lib/core/auth/logto/auth_guard.dart`

- [ ] **Step 1: Create the file**

```dart
import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_reference/core/auth/logto/auth_controller.dart';
import 'package:flutter_reference/core/auth/logto/auth_state.dart';
import 'package:flutter_reference/core/router/app_router.gr.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthGuard extends AutoRouteGuard {
  AuthGuard(this._ref);
  final Ref _ref;

  @override
  Future<void> onNavigation(NavigationResolver resolver, StackRouter router) async {
    await _waitForResolution();

    if (_ref.read(authControllerProvider) is Authenticated) {
      resolver.next();
      return;
    }

    await router.push(const SignInRoute());
    resolver.next(_ref.read(authControllerProvider) is Authenticated);
  }

  Future<void> _waitForResolution() async {
    if (_ref.read(authControllerProvider) is! AuthInitialising) return;
    final completer = Completer<void>();
    final sub = _ref.listenManual<AuthState>(authControllerProvider, (_, next) {
      if (next is! AuthInitialising && !completer.isCompleted) {
        completer.complete();
      }
    });
    try {
      await completer.future;
    } finally {
      sub.close();
    }
  }
}
```

`SignInRoute` reference resolves after Task 12's build_runner run.

- [ ] **Step 2: Suggested commit**

```
feat(auth/logto): add AuthGuard

AutoRouteGuard subclass: awaits AuthInitialising resolution, pushes
SignInRoute over held navigation when unauthed, re-evaluates after
sign-in screen pops. Return-to-route falls out of resolver lifecycle.
```

---

## Task 11: Create `AuthTokenInterceptor`

**Files:**
- Create: `lib/core/auth/logto/auth_token_interceptor.dart`

- [ ] **Step 1: Create the file**

```dart
import 'package:dio/dio.dart';
import 'package:flutter_reference/core/auth/logto/auth_controller.dart';
import 'package:flutter_reference/core/auth/logto/auth_repository_provider.dart';
import 'package:flutter_reference/core/network/dio_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthTokenInterceptor extends Interceptor {
  AuthTokenInterceptor(this._ref);
  final Ref _ref;

  static const _retriedKey = 'auth_retry_attempted';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _ref.read(authRepositoryProvider).backendToken();
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final isAuthError = err.response?.statusCode == 401;
    final alreadyRetried = err.requestOptions.extra[_retriedKey] == true;

    if (!isAuthError || alreadyRetried) {
      handler.next(err);
      return;
    }

    String? freshToken;
    try {
      freshToken = await _ref.read(authRepositoryProvider).backendToken();
    } catch (_) {
      freshToken = null;
    }

    if (freshToken == null) {
      _ref.read(authControllerProvider.notifier).evict();
      handler.next(err);
      return;
    }

    try {
      final retryOptions = err.requestOptions.copyWith(
        headers: {
          ...err.requestOptions.headers,
          'Authorization': 'Bearer $freshToken',
        },
        extra: {...err.requestOptions.extra, _retriedKey: true},
      );
      final response = await _ref.read(dioProvider).fetch(retryOptions);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    }
  }
}
```

The `_retriedKey` flag in `RequestOptions.extra` prevents infinite retry loops.

- [ ] **Step 2: Verify**

Run: `dart analyze lib/core/auth/logto/auth_token_interceptor.dart`
Expected: no issues.

- [ ] **Step 3: Suggested commit**

```
feat(auth/logto): add AuthTokenInterceptor

Dio interceptor — attaches Logto access token on every request.
On 401, attempts one refresh (via backendToken) + retry; evicts
session if refresh fails. _retriedKey flag prevents infinite loops.
```

---

## Task 12: Create `auth_overrides.dart`

**Files:**
- Create: `lib/core/auth/logto/auth_overrides.dart`

- [ ] **Step 1: Create the file**

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bootstrap composition point for Logto auth.
///
/// Empty for v1 (providers are concrete and don't need overriding).
/// Future extensions — eager controller init, env-specific config,
/// test fakes — slot in here so bootstrap touches one stable surface.
final logtoAuthOverrides = <Override>[];
```

- [ ] **Step 2: Suggested commit**

```
feat(auth/logto): add empty logtoAuthOverrides composition point

Bootstrap touches this single file. Empty for v1; future extensions
slot in here.
```

---

## Task 13: Wire `AuthGuard` and `SignInRoute` into `AppRouter`

**Files:**
- Modify: `lib/core/router/app_router.dart`
- Modify: `lib/core/router/app_router_provider.dart`

- [ ] **Step 1: Update `app_router.dart`**

Replace the file with:

```dart
import 'package:auto_route/auto_route.dart';
import 'package:flutter_reference/core/auth/logto/auth_guard.dart';
import 'package:flutter_reference/core/auth/logto/screens/sign_in_screen.dart';
import 'package:flutter_reference/core/logging/log_viewer_screen.dart';
import 'package:flutter_reference/features/example/presentation/screens/example_list_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'app_router.gr.dart';

@AutoRouterConfig()
class AppRouter extends RootStackRouter {
  AppRouter(this._ref);
  final Ref _ref;

  late final _authGuard = AuthGuard(_ref);

  @override
  RouteType get defaultRouteType => const RouteType.adaptive();

  @override
  List<AutoRoute> get routes => [
    AutoRoute(page: ExampleListRoute.page, initial: true, guards: [_authGuard]),
    AutoRoute(page: SignInRoute.page),
    AutoRoute(page: LogViewerRoute.page),
  ];
}
```

- [ ] **Step 2: Update `app_router_provider.dart`**

Replace the file with:

```dart
import 'package:flutter_reference/core/router/app_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final appRouterProvider = Provider<AppRouter>((ref) => AppRouter(ref));
```

- [ ] **Step 3: Run build_runner**

Run: `dart run build_runner build --delete-conflicting-outputs`
Expected: `lib/core/router/app_router.gr.dart` regenerates with `SignInRoute`. No errors. The `SignInRoute` references in `SignInScreen` and `AuthGuard` now resolve.

- [ ] **Step 4: Verify**

Run: `dart analyze lib/core/auth/logto/ lib/core/router/`
Expected: no issues.

- [ ] **Step 5: Suggested commit**

```
feat(router): wire AuthGuard and SignInRoute

AppRouter now takes Ref to construct the guard. ExampleListRoute is
guarded; SignInRoute is registered (non-initial). Adaptive defaults
preserved.
```

---

## Task 14: Wire `AuthTokenInterceptor` into `dio_provider`

**Files:**
- Modify: `lib/core/network/dio_provider.dart`

- [ ] **Step 1: Update the file**

Replace the file body to look like:

```dart
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_reference/core/auth/logto/auth_token_interceptor.dart';
import 'package:flutter_reference/core/env/env.dart';
import 'package:flutter_reference/core/logging/talker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talker_dio_logger/talker_dio_logger.dart';

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: Env.apiBaseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
  dio.interceptors.add(AuthTokenInterceptor(ref));
  dio.interceptors.add(
    TalkerDioLogger(
      talker: talker,
      settings: const TalkerDioLoggerSettings(
        printErrorMessage: true,
        printErrorData: true,
        printRequestHeaders: kDebugMode,
        printResponseHeaders: kDebugMode,
        printRequestData: kDebugMode,
        printResponseData: kDebugMode,
        printResponseMessage: kDebugMode,
        printErrorHeaders: kDebugMode,
      ),
    ),
  );
  ref.onDispose(dio.close);
  return dio;
});
```

`AuthTokenInterceptor` is registered first so logged headers reflect the actual outgoing request (after token attach).

- [ ] **Step 2: Verify**

Run: `dart analyze lib/core/network/dio_provider.dart`
Expected: no issues.

- [ ] **Step 3: Suggested commit**

```
feat(network): register AuthTokenInterceptor first on dio

Token attaches before logger sees the request. On 401 the interceptor
attempts one refresh-and-retry; eviction propagates the original error.
```

---

## Task 15: Wire splash overlay into `app.dart`

**Files:**
- Modify: `lib/app.dart`

- [ ] **Step 1: Update the file**

Replace the file with:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_reference/core/auth/logto/auth_controller.dart';
import 'package:flutter_reference/core/auth/logto/auth_state.dart';
import 'package:flutter_reference/core/auth/logto/screens/splash_screen.dart';
import 'package:flutter_reference/core/router/app_router_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';

class App extends ConsumerStatefulWidget {
  const App({super.key});

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> {
  late final _routerConfig = ref.read(appRouterProvider).config();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);
    return MaterialApp.router(
      title: 'App',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: _routerConfig,
      builder: (context, child) {
        if (state is AuthInitialising) return const SplashScreen();
        return child!;
      },
    );
  }
}
```

The `builder:` runs every navigation, so the overlay flips cheaply with `AuthState`.

- [ ] **Step 2: Verify**

Run: `dart analyze lib/app.dart`
Expected: no issues.

- [ ] **Step 3: Suggested commit**

```
feat(app): show SplashScreen during AuthInitialising

MaterialApp.router builder overlay covers the app while auth state
resolves on cold start.
```

---

## Task 16: Wire `logtoAuthOverrides` into `bootstrap.dart`

**Files:**
- Modify: `lib/bootstrap.dart`

- [ ] **Step 1: Update the file**

Replace the file with:

```dart
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_reference/core/auth/logto/auth_overrides.dart';
import 'package:flutter_reference/core/logging/talker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talker_riverpod_logger/talker_riverpod_logger.dart';

Future<void> bootstrap(Widget Function() builder) async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    talker.handle(details.exception, details.stack, details.summary.toString());
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    talker.handle(error, stack);
    return true;
  };

  runApp(
    ProviderScope(
      overrides: [...logtoAuthOverrides],
      observers: [TalkerRiverpodObserver(talker: talker)],
      child: builder(),
    ),
  );
}
```

The `[...logtoAuthOverrides]` is the brick's swap point — for the Firebase variant this becomes `[...firebaseAuthOverrides]`.

- [ ] **Step 2: Verify**

Run: `dart analyze lib/bootstrap.dart`
Expected: no issues.

- [ ] **Step 3: Suggested commit**

```
feat(bootstrap): compose logtoAuthOverrides into ProviderScope

Single swap point for the brick when the Firebase variant lands.
```

---

## Task 17: Add sign-out button to `ExampleListScreen`

**Files:**
- Modify: `lib/features/example/presentation/screens/example_list_screen.dart`

- [ ] **Step 1: Add imports and update the AppBar actions**

Add these imports near the top (alphabetised):

```dart
import 'package:flutter_reference/core/auth/logto/auth_controller.dart';
```

And update the AppBar `actions:` list to include a sign-out IconButton — final list should look like:

```dart
actions: [
  IconButton(
    icon: sync.isLoading
        ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
        : const Icon(Icons.refresh),
    onPressed: sync.isLoading ? null : () => ref.read(exampleSyncProvider.notifier).refresh(),
  ),
  if (kDebugMode)
    IconButton(
      icon: const Icon(Icons.bug_report),
      tooltip: 'Open log viewer',
      onPressed: () => context.router.push(const LogViewerRoute()),
    ),
  IconButton(
    icon: const Icon(Icons.logout),
    tooltip: 'Sign out',
    onPressed: () async {
      await ref.read(authControllerProvider.notifier).signOut();
      if (!context.mounted) return;
      context.router.replaceAll([const SignInRoute()]);
    },
  ),
],
```

`replaceAll` rather than relying on the guard on next nav — immediate redirect.

- [ ] **Step 2: Verify**

Run: `dart analyze lib/features/example/presentation/screens/example_list_screen.dart`
Expected: no issues.

- [ ] **Step 3: Suggested commit**

```
feat(example): add sign-out IconButton to AppBar

Calls authController.signOut() then router.replaceAll([SignInRoute()])
for immediate redirect. Sits next to refresh + bug-report icons.
```

---

## Task 18: Android platform configuration

**Files:**
- Modify: `android/app/src/main/AndroidManifest.xml`
- Modify: `android/app/build.gradle.kts` (or `build.gradle` if Groovy)

- [ ] **Step 1: Update the manifest**

Open `android/app/src/main/AndroidManifest.xml`. On the `<application>` tag, add the two attributes:

```xml
<application
    android:label="..."
    android:icon="..."
    android:allowBackup="false"
    android:fullBackupContent="false">
```

Inside `<application>` (alongside the existing `<activity>` for MainActivity), add:

```xml
<activity
    android:name="com.linusu.flutter_web_auth_2.CallbackActivity"
    android:exported="true">
    <intent-filter android:label="flutter_web_auth_2">
        <action android:name="android.intent.action.VIEW" />
        <category android:name="android.intent.category.DEFAULT" />
        <category android:name="android.intent.category.BROWSABLE" />
        <data android:scheme="io.logto" />
    </intent-filter>
</activity>
```

If `Env.authRedirectUri` was customised away from `io.logto://callback`, change `android:scheme` to match the custom scheme.

- [ ] **Step 2: Update minSdk**

Open `android/app/build.gradle.kts` (or `build.gradle`). In the `defaultConfig` block, ensure `minSdk` is at least 18:

```kotlin
defaultConfig {
    // existing entries
    minSdk = 18
}
```

(If you're already on a higher value, no change needed.)

- [ ] **Step 3: Verify Android build configures**

Run: `flutter build apk --debug` (or `flutter run` on a connected device/emulator).
Expected: build completes. App launches.

- [ ] **Step 4: Suggested commit**

```
chore(android): wire flutter_web_auth_2 callback for Logto

CallbackActivity intent-filter for io.logto scheme, allowBackup off
to prevent secure-storage key unwrapping on backup-restore, minSdk 18.
```

---

## Task 19: Update `template-foundations.md` and `pending.md`

**Files:**
- Modify: `docs/template-foundations.md`
- Modify: `docs/pending.md`

- [ ] **Step 1: Add an "Auth (Logto variant)" section to foundations**

Insert as a new `### Auth (Logto variant)` section under "Decided foundations", sibling to "Routing — auto_route" and "Logging — Talker". Use this content (paths, snippets, tradeoffs already covered in the spec — keep it tight, don't duplicate the spec verbatim):

```markdown
### Auth (Logto variant)

The brick will eventually offer two auth providers as parallel folders under `lib/core/auth/`. The first shipped variant is Logto; Firebase will follow with the same folder convention. Each folder is self-contained — there's no shared abstract base because the providers' SDKs diverge enough (Logto's redirect-flow vs Firebase's in-app credentials, access-token-per-resource vs single ID token) that any common contract would over-fit one or under-fit the other.

**Layout:**

```
lib/core/auth/logto/
  user.dart                 # freezed User
  auth_state.dart           # sealed AuthState (3 variants)
  auth_repository.dart      # imperative wrapper over LogtoClient
  auth_repository_provider.dart
  auth_controller.dart      # Notifier<AuthState>, durable session
  sign_in_controller.dart   # AutoDispose AsyncNotifier<void>, operation state
  auth_guard.dart           # AutoRouteGuard subclass
  auth_token_interceptor.dart
  auth_overrides.dart       # composition point for bootstrap
  screens/
    splash_screen.dart      # plain widget, not a route
    sign_in_screen.dart     # @RoutePage()
```

**Architecture (scope: cold-start session resolution + return-to-original-route + 401 token-revocation handling):**

- **Splash overlay via `MaterialApp.router(builder:)`** during `AuthInitialising`. Not a route.
- **`AuthGuard` awaits resolution** before deciding navigation. Single source of routing decisions — no parallel App-level listener.
- **Return-to-route is automatic** — the guard's `NavigationResolver` holds the original navigation; it pushes `SignInRoute` over the held nav, awaits dismissal, then resolves.
- **`AuthTokenInterceptor`** attaches Logto access tokens (`getAccessToken(resource: Env.apiResource)`), and on 401 attempts one refresh-and-retry; on refresh failure, calls `authController.evict()` and propagates the error.

**State machinery split — session vs operation.** `AuthController` (Notifier, keep-alive) owns the durable `AuthState`. `SignInController` (AutoDispose AsyncNotifier) owns the in-flight sign-in operation for the screen's UX. A failed sign-in (browser dismissal, network error) does NOT mutate `AuthState`. Same convention as `exampleListProvider` + `exampleSyncProvider`.

**Errors during init fall through to `Unauthenticated`** rather than introducing an `AuthInitialisationFailed` variant. Safer default; logged via talker. The richer error UX is layered on later when a real "device offline at launch" UX requirement appears.

**Why no abstract `AuthRepository` base.** Per the brick's full-folder-isolation strategy, the Logto and Firebase variants are concrete classes with potentially diverging method signatures. Brick swap = "include this folder, exclude that one"; consumers only ever see one impl in the generated codebase.

**Bootstrap composition.** `lib/core/auth/logto/auth_overrides.dart` exports `final logtoAuthOverrides = <Override>[];` (empty for v1). `bootstrap.dart` spreads it into `ProviderScope.overrides`. The Firebase variant exposes `firebaseAuthOverrides`; the brick swap is one import change.

**Env constants:** `LOGTO_ENDPOINT`, `LOGTO_APP_ID`, `AUTH_REDIRECT_URI` (default `io.logto://callback`), `AUTH_POST_SIGN_OUT_URI` (default `io.logto://home`), `API_RESOURCE` (no default — must be provided per project).

**Platform config.** Android requires the `flutter_web_auth_2.CallbackActivity` intent-filter for the redirect scheme, `allowBackup="false"`, and `minSdk = 18`. iOS requires nothing. Logto admin needs the redirect URIs and an API resource registered to match `Env.apiResource`.

**Pending (auth-adjacent):**

- Firebase variant in `lib/core/auth/firebase/`.
- `AuthInitialisationFailed` state variant + retry UX on splash (D scope).
- Concurrent-request refresh queueing (when measurably bites).
- Multi-resource access tokens (when a project genuinely has multiple backends).
- Multi-tenant orgs via `getOrganizationToken`.
```

- [ ] **Step 2: Update `pending.md`**

Remove the existing "Auth scaffolding" subsection entries that this slice covers (`AuthRepository` shell, token storage, refresh interceptor, `authStateProvider`, route guards). Replace the section with:

```markdown
## Auth scaffolding

- [ ] **Firebase variant** — parallel implementation in `lib/core/auth/firebase/`. Same folder convention as Logto; bodies use `firebase_auth` SDK; `signIn` takes credentials in-app rather than redirect-flow. Brick variable `auth_provider: logto | firebase` selects which folder is generated.
- [ ] **`AuthInitialisationFailed` state variant** — when a real "offline at launch" UX requirement appears. Splash gains a retry button; guard distinguishes "can't verify" from "definitely unauthed".
- [ ] **Concurrent-request refresh queueing** — when 5+ simultaneous 401s become a measurable problem.
- [ ] **Multi-tenant orgs** — `getOrganizationToken` integration.
```

Also remove the "Per-error-type UI patterns" item from the UX section if it overlaps with auth — it likely stays since it covers `ApiException` branching beyond auth.

- [ ] **Step 3: Suggested commit**

```
docs: capture Logto auth slice in template-foundations + pending

New "Auth (Logto variant)" section under decided foundations covers
layout, architecture (scope C), state machinery split, and bootstrap
composition. pending.md updated to drop completed bullets and add the
Firebase variant entry.
```

---

## Verification (manual end-to-end smoke)

After all tasks complete:

1. Run with valid env vars:
   ```
   flutter run --dart-define-from-file=env/dev.json
   ```
   (Or individual `--dart-define` flags for `LOGTO_ENDPOINT`, `LOGTO_APP_ID`, `API_RESOURCE`.)
2. Cold start: splash shows briefly → if no session, `SignInScreen` should be pushed.
3. Tap "Sign in with Logto" → system browser opens to your Logto sign-in page → complete sign-in → returns to `ExampleListRoute`.
4. Tap the sign-out IconButton → returns to `SignInScreen`.
5. Sign in again → `replaceAll` to `ExampleListRoute` (post-sign-out flow validates).
6. If you have a 401-returning endpoint to test against, verify the interceptor logs a single retry before either succeeding or evicting.

If any of those break, the relevant task's commit is the bisect target.

---

## Self-Review Notes (writing-plans skill)

- **Spec coverage:** Each spec section maps to at least one task. File layout (Tasks 3–12), routing/guard (Task 10, 13), 401 handling (Task 11, 14), wiring (Tasks 14–17), platform config (Task 18), docs (Task 19).
- **Placeholder scan:** No "TBD"/"TODO"/"add error handling" — all code blocks contain the actual implementation.
- **Type consistency:** `AuthState` variants, `AuthRepository` method names, `Env` constant names, and provider names (`authControllerProvider`, `signInControllerProvider`, `authRepositoryProvider`) match across all tasks.
- **Caveat documented:** the `OpenIdClaims` field-name mapping in Task 5 may need a tweak if the installed `logto_dart_sdk` exposes claims under different accessor names — flagged inline.