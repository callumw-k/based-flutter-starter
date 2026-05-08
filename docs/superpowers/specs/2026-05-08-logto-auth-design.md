# Logto Auth Slice — Design

**Date:** 2026-05-08
**Status:** Approved, ready for implementation plan
**Brick context:** First of two planned auth provider variants for the `flutter_reference` Mason brick. Firebase variant follows in a parallel folder and brick variant.

---

## Purpose

Ship the first concrete auth implementation for the brick: a self-contained `lib/core/auth/logto/` folder integrating Logto via `logto_dart_sdk`. The slice covers cold-start session resolution, sign-in/sign-out, route protection, return-to-original-route after sign-in, and 401 / token-revocation handling against a custom backend (intended for .NET, but works against any OIDC-validating server).

The implementation is fully isolated to its folder — no shared abstract base class with the eventual Firebase variant. The brick's swap is "include this folder, exclude that one."

## Scope

**In:** sign-in, sign-out, splash gate during auth resolution, auth-guarded route, return-to-original-route after sign-in, access-token attach on outbound Dio requests, 401-then-refresh-then-retry-or-evict pattern.

**Out:** first-class error states in `AuthState` (failed-init UX), in-app log viewer changes, multi-tenant orgs, multi-resource access tokens, request cancellation, queue-concurrent-requests-during-refresh, sign-up / forgot-password flows, profile screen, role/scope-based authorisation, tests.

## Architecture

**Pattern:** splash overlay via `MaterialApp.router(builder: ...)` plus an `AuthGuard` that awaits auth-state resolution before deciding navigation. Single source of routing decisions: the guard. No App-level navigation listener. No splash route.

**Why this pattern over alternatives:**

- **Splash overlay** keeps `MaterialApp.router` always mounted, so the router's lifecycle isn't tied to auth state. The overlay is one `builder:` line in `app.dart`.
- **Guard awaits resolution** instead of resolving immediately and letting an App-level listener push corrections. Single decision point — easier to reason about than two cooperating mechanisms that have to agree.
- **Splash is not a route** because making it a route forces a routing artefact for what's really transient state, and it makes deep-linking awkward (the deep-link target has to be remembered separately from the router's stack).

**State machinery:**

- `AuthRepository` (concrete class, wraps `LogtoClient`) — only this class knows about the Logto SDK.
- `AuthController extends Notifier<AuthState>` — durable session state, keep-alive.
- `SignInController extends AutoDisposeAsyncNotifier<void>` — operation state for the sign-in screen, separate from durable session state.

The session-vs-operation split mirrors the existing `exampleListProvider` (durable) + `exampleSyncProvider` (transient) pattern. A failed sign-in does NOT mutate `AuthState`; the screen's local AsyncNotifier handles UX feedback.

## File Layout

All new files in `lib/core/auth/logto/`:

```
lib/core/auth/logto/
  user.dart                       # freezed User
  auth_state.dart                 # sealed AuthState
  auth_repository.dart            # imperative wrapper over LogtoClient
  auth_repository_provider.dart
  auth_controller.dart
  auth_controller_provider.dart
  sign_in_controller.dart
  sign_in_controller_provider.dart
  auth_guard.dart                 # AutoRouteGuard subclass
  auth_token_interceptor.dart     # Dio interceptor (attach + 401 handling)
  auth_overrides.dart             # exported List<Override> for bootstrap composition
  screens/
    splash_screen.dart            # plain widget, not a route
    sign_in_screen.dart           # @RoutePage()
```

**Conventions:**

- **One concept per file.** `auth_repository.dart` holds the class; `auth_repository_provider.dart` holds the Riverpod provider. Same split for the two controllers. Class-vs-wiring rule, applied within the auth folder.
- **No abstract base class.** Logto's `AuthRepository` is concrete. Firebase's eventual `AuthRepository` will be a different concrete class in a parallel folder, with potentially different method signatures (e.g. `signIn` taking credentials vs taking nothing). Sharing surface across providers via abstraction would either over-fit Logto or under-fit Firebase.
- **Screens go in `screens/`** even within the auth folder. Mirrors the feature presentation convention.
- **`auth_overrides.dart` is the bootstrap composition point.** Empty list for v1 (no abstract providers to override), but the file exists so that bootstrap touches one stable surface — future extensions (eager init, env-specific overrides, test fakes) slot in here.

Modifications to existing files:

- `lib/core/env/env.dart` — five new compile-time constants.
- `lib/core/router/app_router.dart` — `AppRouter` takes `Ref`, holds `late final _authGuard`, registers `SignInRoute`, attaches guard to `ExampleListRoute`.
- `lib/core/router/app_router_provider.dart` — passes `ref` to `AppRouter`.
- `lib/core/network/dio_provider.dart` — adds `AuthTokenInterceptor(ref)` as the first interceptor.
- `lib/app.dart` — `_AppState.build` adds `MaterialApp.router(builder: ...)` showing splash on `AuthInitialising`.
- `lib/bootstrap.dart` — imports `logtoAuthOverrides`, spreads into `ProviderScope.overrides`.
- `lib/features/example/presentation/screens/example_list_screen.dart` — sign-out IconButton in AppBar actions.
- `pubspec.yaml` — adds `logto_dart_sdk: ^3.0.0`.

## Domain Types

**`User` — `lib/core/auth/logto/user.dart`:**

```dart
@freezed
abstract class User with _$User {
  const factory User({
    required String id,        // OIDC `sub` claim
    required String? email,
    required String? name,
    required String? picture,
  }) = _User;
}
```

`email` is `String?` because Logto allows username- or phone-based sign-in. All four fields are sourced from `OpenIdClaims` returned by `LogtoClient.idTokenClaims`. Brick consumers add fields (phone, username, custom claims) when their UI needs them.

**`AuthState` — `lib/core/auth/logto/auth_state.dart`:**

```dart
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

Three variants. No error variant — failed init / refresh transitions to `Unauthenticated` (safer default; D-scope error UX is layered on later when needed).

Manual sealed hierarchy (not freezed) — same convention as `ApiException`. Pattern matching gives us destructuring without needing `copyWith`.

## State Machinery

**`AuthRepository` (concrete, wraps `LogtoClient`):**

```dart
class AuthRepository {
  AuthRepository(this._client);
  final LogtoClient _client;

  Future<User?> currentUser() async {
    if (!await _client.isAuthenticated) return null;
    final claims = await _client.idTokenClaims;
    return claims == null ? null : User(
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

**`AuthController` (durable session):**

```dart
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

`_resolve` swallows errors into `Unauthenticated` and logs to talker. Scope C explicitly forgoes the AuthInitialisationFailed variant.

**`SignInController` (operation state):**

```dart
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

Auto-dispose — only matters while `SignInScreen` is mounted. `retry: null` — sign-in is one-shot, default exponential backoff would silently re-attempt the browser flow.

## Routing & Guard

**`AuthGuard`:**

```dart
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

**Return-to-route is automatic.** The guard's `resolver` holds the original navigation. We push `SignInRoute` over the held nav, await dismissal (`router.push` returns when the pushed route pops), then resolve the original. No explicit `returnTo` storage needed.

**`AppRouter` updates:**

```dart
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

`appRouterProvider` passes `ref`:

```dart
final appRouterProvider = Provider<AppRouter>((ref) => AppRouter(ref));
```

**`SignInScreen`:**

```dart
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

**Why `maybePop` then `replaceAll` fallback:** when sign-in happens via the guard's push (cold-start, deep-link), `SignInRoute` sits atop a held navigation — `maybePop` returns to that held route. When sign-in happens after a previous sign-out via `replaceAll([SignInRoute()])`, `SignInRoute` is the only route on the stack — `maybePop` returns `false` and we fall through to `replaceAll([ExampleListRoute()])`. One screen, both flows.

**`SplashScreen`** (plain widget, not a route):

```dart
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
```

**App-level overlay — `lib/app.dart`:**

```dart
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

**Sign-out trigger — `ExampleListScreen` AppBar:**

A `Icons.logout` IconButton next to the existing refresh + bug-report icons. On tap:

```dart
() async {
  await ref.read(authControllerProvider.notifier).signOut();
  if (!context.mounted) return;
  context.router.replaceAll([const SignInRoute()]);
}
```

`replaceAll` rather than relying on the guard re-evaluating on next nav — immediate redirect feels right for sign-out UX.

## 401 Token Handling

**`AuthTokenInterceptor`:**

```dart
class AuthTokenInterceptor extends Interceptor {
  AuthTokenInterceptor(this._ref);
  final Ref _ref;

  static const _retriedKey = 'auth_retry_attempted';

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await _ref.read(authRepositoryProvider).backendToken();
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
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
        headers: {...err.requestOptions.headers, 'Authorization': 'Bearer $freshToken'},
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

**Flow:**

- `onRequest` attaches a fresh token. Logto's SDK auto-refreshes internally, so this is cheap.
- `onError` only acts on 401, only once per request (`_retriedKey` flag prevents loops).
- Refresh attempt = `backendToken()` again — triggers Logto's internal refresh-token flow if the cached token is expired. `null` means the SDK has nothing to refresh (session gone) → evict.
- Retry path uses `dio.fetch(retryOptions)` so the full chain (including the logger) sees the retry. On success, `handler.resolve(response)` returns to the original caller as if the first attempt succeeded.

**Registration order in `dio_provider.dart`:**

```dart
dio.interceptors.add(AuthTokenInterceptor(ref));
dio.interceptors.add(TalkerDioLogger(...));
```

Token first — request headers reflect what actually goes out by the time the logger sees them.

## Wiring

**`lib/core/env/env.dart` additions:**

```dart
static const String logtoEndpoint = String.fromEnvironment('LOGTO_ENDPOINT');
static const String logtoAppId = String.fromEnvironment('LOGTO_APP_ID');
static const String authRedirectUri = String.fromEnvironment(
  'AUTH_REDIRECT_URI', defaultValue: 'io.logto://callback',
);
static const String authPostSignOutUri = String.fromEnvironment(
  'AUTH_POST_SIGN_OUT_URI', defaultValue: 'io.logto://home',
);
static const String apiResource = String.fromEnvironment('API_RESOURCE');
```

**`lib/core/auth/logto/auth_overrides.dart`:**

```dart
final logtoAuthOverrides = <Override>[];
```

Empty for v1; the file exists as the bootstrap composition point.

**`lib/bootstrap.dart`:**

```dart
runApp(
  ProviderScope(
    overrides: [...logtoAuthOverrides],
    observers: [TalkerRiverpodObserver(talker: talker)],
    child: builder(),
  ),
);
```

**`pubspec.yaml`:**

```yaml
dependencies:
  logto_dart_sdk: ^3.0.0
```

## Platform Configuration

**Android — `android/app/src/main/AndroidManifest.xml`:**

```xml
<application android:allowBackup="false" android:fullBackupContent="false">
  <!-- existing entries -->
  <activity android:name="com.linusu.flutter_web_auth_2.CallbackActivity"
            android:exported="true">
    <intent-filter android:label="flutter_web_auth_2">
      <action android:name="android.intent.action.VIEW" />
      <category android:name="android.intent.category.DEFAULT" />
      <category android:name="android.intent.category.BROWSABLE" />
      <data android:scheme="io.logto" />
    </intent-filter>
  </activity>
</application>
```

**Android — `android/app/build.gradle.kts`:** `minSdk = 18` minimum.

**iOS:** none. `ASWebAuthenticationSession` handles the redirect natively.

**Logto admin (consumer does post-generation):**

1. Create a Native application in Logto admin.
2. Set Redirect URI: `io.logto://callback`.
3. Set Post sign-out URI: `io.logto://home`.
4. Create an API resource matching `Env.apiResource`.
5. Grant the native app permissions to the API resource.

Documented in `template-foundations.md`, not as Dart code.

## Documentation Updates

After implementation:

- **`docs/template-foundations.md`** — new "Auth (Logto variant)" section under decided foundations, sibling to "Routing" and "Networking — Dio provider". Covers folder layout, controller/repository split, scope-C return-to-route flow, 401 interceptor.
- **`docs/pending.md`** — drop the auth scaffolding bullets this slice covers (`AuthRepository` shell, token storage, refresh interceptor, `authStateProvider`, route guards). Add a new bullet for the Firebase variant. Leave CancelToken / retry interceptor entries — they're separate concerns.

## Brick Implications

Two brick variables relevant to this slice:

- `auth_provider`: `logto` | `firebase` — selects which folder under `lib/core/auth/` is generated, and which import is used in `bootstrap.dart`'s `overrides` line.
- `bundle_id` (existing): used to derive `io.logto://...` redirect URIs if we want them per-app rather than the literal `io.logto`.

Mason post-gen hook should remind the user about Logto admin config and the Android manifest entries — these can't be auto-applied because they require values from the consumer's Logto instance.

## Out of Scope (revisit later)

- **`AuthInitialisationFailed`** state variant + retry UX on splash — D scope; layer on when first real "device offline at launch" UX requirement appears.
- **Concurrent-request refresh queueing** — relevant when 5+ simultaneous requests 401 at once. Logto SDK serialises refresh internally so the duplication is cache hits, not refresh storms. Add when measurably bites.
- **CancelToken pattern** — separate concern, tracked in `pending.md`.
- **Retry interceptor** for transient 5xx — separate concern, tracked in `pending.md`. Ordering with `AuthTokenInterceptor` will need attention when added (retry should sit between auth and logger, or share the auth interceptor's retry-flag pattern).
- **Multi-tenant orgs** — Logto supports them via `getOrganizationToken`. Not used by v1.
- **Multiple API resources** — `Env.apiResource` is a single value. If multiple backends are needed, change `backendToken` to take a resource argument and adjust the interceptor.
- **Sign-up / forgot password flows** — Logto's hosted sign-in handles these in-browser; no app-side work needed.
- **Profile screen / role-based authorisation** — app-specific; brick stays minimal.