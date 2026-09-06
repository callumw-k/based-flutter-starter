# Pending Work

Working checklist of known gaps in the template, ordered by priority. Items move from "Backlog" → "In progress" → deleted when shipped (the work itself lives in code; this file tracks intent only).

When picking up an item, move it to **In progress** and link to any relevant scratch notes or
sub-decisions.

---

## In progress

_(none yet — add items here when actively working on them)_

---

## Unclear / needs clarifying

- [ ] Check the guard for the example error repo states on write. _(intent unclear — verify before actioning)_

---

## Networking & data layer

- [ ] **Retry interceptor** — `dio_smart_retry` or hand-rolled exponential backoff for transient
  5xx + timeouts. Ordering with `AuthTokenInterceptor` matters (retry should sit between auth and
  logger; or share the `_retriedKey` flag pattern).
- [ ] **Request cancellation** — establish a `CancelToken` pattern; attach via `ref.onDispose` in
  providers that fire long-running requests.

---

## Auth — additional variants

- [ ] **Firebase variant** — parallel implementation in `lib/core/auth/firebase/`. In-app
  credentials (email/password + OAuth providers), Firebase ID token attached on backend requests.
  Different `signIn` signature than Logto.
- [ ] **Custom JWT variant** — own-backend escape hatch. Repository hits `/auth/sign-in` on
  `apiBaseUrl`, gets back access + refresh tokens, stores via `flutter_secure_storage`. Most code of
  any variant; consumer writes the matching backend endpoints.

---

## UX / behaviour

- [ ] **Per-error-type UI patterns** — error UX that branches on the typed `ApiException` (offline
  banner, retry button, validation form errors). The `AuthException` → sign-in redirect path is
  already wired via the auth eviction flow; the others aren't.
- [ ] **Background sync triggers** — pattern for "refetch on app resume" via
  `WidgetsBindingObserver` or equivalent; periodic intervals if relevant.
- [ ] **Offline indicator** — explicit "you're offline" UX when `refreshAll` consistently fails.
  Possibly via `connectivity_plus`.

---

## Code quality

- [ ] **Linting baseline** — currently `flutter_lints`. Reconsider against `very_good_analysis` or a
  curated custom set; add `custom_lint` if any rule needs `custom_lint` plugins. Note: changing the
  baseline now means brick consumers will pick up the new lints on their next regeneration.
- [ ] **Tests** — deferred until explicitly requested. When adopted: smoke tests for screens,
  repository tests with `MockHttpClientAdapter`, drift in-memory for DB tests, golden tests for
  theming.

---

## Mason brick concerns

v1 brick shipped — five fill-in variables (`project_name`, `app_name`, `description`, `org_name`,
`auth_redirect_scheme`), no auth/drift opt-out variants, post_gen hook automating `flutter create` +
AndroidManifest patch (CallbackActivity insertion + taskAffinity strip) + `flutter pub get` +
`build_runner` + `git init`. Sync workflow via `dart run tool/sync.dart` from the based_flutter
checkout. Brick lives in the sibling repo at `~/Documents/projects/active/based_flutter/`.

- [ ] **Auth opt-out variant** — add `auth_provider: none | logto` to the brick; `none` strips
  `lib/core/auth/`, removes auth wiring from `bootstrap`, `dio_provider`, the router.
- [ ] **Additional auth variants in brick** — Firebase + custom JWT (depend on the parallel folders
  landing in flutter_reference first; see "Auth — additional variants" above).
- [ ] **Drift opt-out variant** — `use_drift: y/n` flag.
- [ ] **Brick distribution beyond local --path** — push based_flutter to a git host (Gitea / GitHub)
  and document the `mason add --git-url ...` flow.

---

## Lower-priority / when it bites

- [ ] **Flavours** — `main_dev.dart` / `main_prod.dart` plus Android/iOS native build configuration.
- [ ] **Localisation** — `flutter_localizations` + `intl` or `slang`. Folder layout for `.arb`
  /locale files.
- [ ] **`SystemUiOverlayStyle` / edge-to-edge** — wire when a real screen breaks under defaults.
- [ ] **`shared_preferences` provider** — when first feature needs it. Auth's
  `flutter_secure_storage` need is already met internally by `logto_dart_sdk`, no separate provider
  required.
- [ ] **CI** — lint/test/build pipeline.