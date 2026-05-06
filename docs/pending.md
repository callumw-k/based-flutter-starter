# Pending Work

Working checklist of known gaps in the template, ordered by priority. Items move from "Backlog" → "In progress" → deleted when shipped (the work itself lives in code; this file tracks intent only).

When picking up an item, move it to **In progress** and link to any relevant scratch notes or sub-decisions.

---

## In progress

_(none yet — add items here when actively working on them)_

---

## Networking & data layer

- [ ] **Typed API exceptions** — sealed `ApiException` hierarchy in `lib/core/errors/api_exception.dart` (`NetworkException`, `AuthException`, `ValidationException`, `ServerException`, `UnknownException`). Plus a Dio interceptor that translates `DioException` → typed exceptions, so repositories can throw structured errors.
- [ ] **Retry interceptor** — `dio_smart_retry` or hand-rolled exponential backoff for transient 5xx + timeouts.
- [ ] **Request cancellation** — establish a `CancelToken` pattern; attach via `ref.onDispose` in providers that fire long-running requests.
- [ ] **In-app log viewer** — `TalkerScreen` from `talker_flutter` for debug builds, gated behind a button or shake gesture.

---

## Auth scaffolding

- [ ] **`AuthRepository` shell** — pure Dart class with `signIn`, `signOut`, `currentUser` methods. No backend choice baked in (Firebase, custom JWT, etc. left to consumer).
- [ ] **Token storage** — `flutter_secure_storage`-backed wrapper. File: `lib/core/auth/token_store.dart`.
- [ ] **Refresh interceptor** — catches 401, attempts refresh via `AuthRepository`, retries the original request, evicts on refresh failure.
- [ ] **`authStateProvider`** — sealed `AuthState` (`Unauthenticated` / `Authenticated(User)` / `Loading`).
- [ ] **Route guards** — deferred until `auto_route` lands; guard auth-protected routes against `authStateProvider`.

---

## UX / behaviour

- [ ] **Per-error-type UI patterns** — error UX that branches on the typed `ApiException` (offline banner, retry button, redirect to sign-in). Depends on typed exceptions above.
- [ ] **Background sync triggers** — pattern for "refetch on app resume" via `WidgetsBindingObserver` or equivalent; periodic intervals if relevant.
- [ ] **Offline indicator** — explicit "you're offline" UX when `refreshAll` consistently fails. Possibly via `connectivity_plus`.

---

## Routing

- [ ] **`auto_route` installation + scaffolding** — `app_router.dart` in `lib/core/router/`, generated route definitions, swap `app.dart`'s `MaterialApp` to `MaterialApp.router`.
- [ ] **Auth-gated routes** — once both `auto_route` and the auth scaffolding land.

---

## Code quality

- [ ] **Linting baseline** — choose between `flutter_lints` (current), `very_good_analysis`, or a curated custom set. Add `custom_lint` if any rule needs `custom_lint` plugins.
- [ ] **Tests** — deferred until explicitly requested. When adopted: smoke tests for screens, repository tests with `MockHttpClientAdapter`, drift in-memory for DB tests, golden tests for theming.

---

## Mason brick concerns

- [ ] **Brick variable design** — what becomes templated: `project_name` (snakeCase for package name), `org_id`, `app_name`, seed colour, `use_drift` flag, `use_auth` flag, etc.
- [ ] **`pre_gen` / `post_gen` hooks** — post-generation: `flutter pub get`, initial `dart run build_runner build`, optionally `flutter create --platforms=...` for the consumer's target platforms.
- [ ] **Brick README** — what the consumer needs to do post-generation: env vars, build_runner, first run.

---

## Lower-priority / when it bites

- [ ] **Flavours** — `main_dev.dart` / `main_prod.dart` plus Android/iOS native build configuration.
- [ ] **Localisation** — `flutter_localizations` + `intl` or `slang`. Folder layout for `.arb`/locale files.
- [ ] **`SystemUiOverlayStyle` / edge-to-edge** — wire when a real screen breaks under defaults.
- [ ] **`shared_preferences` / `flutter_secure_storage` providers** — when first feature needs them (auth probably triggers `flutter_secure_storage` first).
- [ ] **CI** — lint/test/build pipeline.
