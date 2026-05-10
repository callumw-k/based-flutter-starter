# Collapse Auth Providers Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Collapse `authControllerProvider` (`AsyncNotifier<bool>`), `currentUserProvider` (`FutureProvider<AuthUser?>`), and `signInControllerProvider` (`AsyncNotifier<void>`) into a single `authControllerProvider` of type `AsyncNotifier<AuthState>` where `AuthState` is a sealed `SignedIn(user) | SignedOut()` union. Eliminates a known race (`currentUserProvider` recompute lagging behind `authController` state changes), cuts redundant SDK round-trips, and stops conflating "loading", "error", and "signed out" into a single `null` value.

**Architecture:** Single source of truth via a sealed `AuthState`. `SignedIn` carries the `AuthUser` (non-nullable inside the variant). `SignedOut` is a const empty marker. `AsyncLoading` and `AsyncError` continue to be expressed by `AsyncValue` itself, so the data type cleanly separates "we don't know yet" (loading/error) from "we know they're signed out" (`SignedOut`). The controller's `signIn()` calls the SDK then re-checks `currentUser()` to defend against the Logto SDK's silent-success failure mode (returns normally without authenticating).

**Tech Stack:** Riverpod 3, `logto_dart_sdk ^3.0.0`, `auto_route ^11.x`, dio. Sealed class is plain Dart 3 (no freezed) — there's no codegen need beyond two trivial constructors.

**Spec:** None — this refactor was discussed inline in chat. Driver was a sign-in screen race where `next is AsyncData` fired before `currentUserProvider` had recomputed, plus general feeling that the three-provider chain was over-engineered for a starter template.

**House rule:** Plan does not run `git commit`. Each task ends with a suggested commit message — apply manually when you're ready.

**No tests:** Per repo convention (see `pending.md` "Tests"), this plan does not add tests. Verification is `flutter analyze` plus a manual smoke test of cold-start, sign-in, sign-out, and 401-eviction flows.

---

## Task 1: Collapse the providers

**Files:**
- Create: `lib/core/auth/logto/auth_state.dart`
- Modify: `lib/core/auth/logto/auth_controller.dart`
- Modify: `lib/core/auth/logto/auth_change_listenable.dart`
- Modify: `lib/core/auth/logto/auth_guard.dart`
- Modify: `lib/core/auth/logto/screens/sign_in_screen.dart`
- Delete: `lib/core/auth/logto/sign_in_controller.dart`
- Delete: `lib/core/auth/logto/current_user_provider.dart`

This task is a single commit because intermediate states leave the project uncompilable (changing `AuthController`'s type breaks every consumer). Steps are ordered so the diff is easy to read; the project should only be re-analysed after all file changes are in place.

- [ ] **Step 1: Create `auth_state.dart`**

Create `lib/core/auth/logto/auth_state.dart` with these contents:

```dart
import 'package:flutter_reference/core/auth/logto/auth_user.dart';

sealed class AuthState {
  const AuthState();
}

class SignedIn extends AuthState {
  const SignedIn(this.user);
  final AuthUser user;
}

class SignedOut extends AuthState {
  const SignedOut();
}
```

No freezed: equality isn't compared anywhere (consumers always pattern-match or `is`-check), and Dart 3's native sealed class is enough. If a future consumer needs structural equality on `SignedIn`, that's the moment to introduce freezed here.

- [ ] **Step 2: Replace `auth_controller.dart` contents**

Full new file contents:

```dart
import 'package:flutter_reference/core/auth/logto/auth_repository.dart';
import 'package:flutter_reference/core/auth/logto/auth_state.dart';
import 'package:flutter_reference/core/logging/talker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final authControllerProvider = AsyncNotifierProvider<AuthController, AuthState>(AuthController.new);

class AuthController extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    final user = await authRepository.currentUser();
    return user == null ? const SignedOut() : SignedIn(user);
  }

  Future<void> signIn() async {
    state = const AsyncLoading();
    try {
      await authRepository.signIn();
      final user = await authRepository.currentUser();
      if (user == null) {
        throw StateError('Sign-in completed but no user found');
      }
      state = AsyncData(SignedIn(user));
    } catch (e, st) {
      talker.error('[AuthController] sign-in failed', e, st);
      state = AsyncError(e, st);
    }
  }

  Future<void> signOut() async {
    try {
      await authRepository.signOut();
    } catch (e, st) {
      talker.error('Remote sign-out failed; evicting locally anyway', e, st);
    } finally {
      state = const AsyncData(SignedOut());
    }
  }

  void evict() => state = const AsyncData(SignedOut());
}
```

Notes:
- `build()` resolves to a concrete `AuthState`. Cold-start `currentUser()` is the same SDK cost as the previous `isSignedIn()` call (`isAuthenticated` + `idTokenClaims`); no extra network.
- `refresh()` is gone. The only previous caller was `SignInController`, which is being deleted.
- `signIn()` re-checks `currentUser()` after the SDK call to defend against the Logto SDK's silent-success path (returning normally without authenticating). If `currentUser()` is null we throw, which produces an `AsyncError` — UI sees a real failure.
- `signOut()` and `evict()` no longer call `ref.invalidate(currentUserProvider)` — `currentUserProvider` is being deleted.

- [ ] **Step 3: Replace `auth_change_listenable.dart` contents**

Full new file contents:

```dart
import 'package:auto_route/auto_route.dart';
import 'package:flutter_reference/core/auth/logto/auth_controller.dart';
import 'package:flutter_reference/core/auth/logto/auth_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthChangeListenable extends ReevaluateListenable {
  AuthChangeListenable(Ref ref) {
    ref.listen(authControllerProvider, (previous, next) {
      if ((previous?.value, next.value) case (SignedIn(), SignedOut()) || (SignedOut(), SignedIn())) {
        notifyListeners();
      }
    });
  }
}

final authChangeListenableProvider = Provider<AuthChangeListenable>((ref) {
  final listenable = AuthChangeListenable(ref);
  ref.onDispose(listenable.dispose);
  return listenable;
});
```

The `if-case` pattern matches a `(prev, curr)` record against the two transitions we care about. Anything else — loading edges, errors, missing previous state — falls through because the patterns don't match. The sealed `AuthState` carries the filtering for free; no explicit `isLoading`/`hasError` guards needed.

- [ ] **Step 4: Replace `auth_guard.dart` contents**

Full new file contents:

```dart
import 'package:auto_route/auto_route.dart';
import 'package:flutter_reference/core/auth/logto/auth_controller.dart';
import 'package:flutter_reference/core/auth/logto/auth_state.dart';
import 'package:flutter_reference/core/router/app_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthGuard extends AutoRouteGuard {
  AuthGuard(this._ref);

  final Ref _ref;

  @override
  Future<void> onNavigation(NavigationResolver resolver, StackRouter router) async {
    final state = await _ref.read(authControllerProvider.future).catchError((_) => const SignedOut());

    switch (state) {
      case SignedIn():
        resolver.next();
      case SignedOut():
        resolver.redirectUntil(SignInRoute(onSuccess: (success) => resolver.next(success)));
    }
  }
}
```

`.catchError((_) => const SignedOut())` keeps the same "treat AsyncError on cold-start as signed out" decision as before — safer default than crashing the splash. The body is now an exhaustive switch; if a third `AuthState` variant is ever added, the analyser will flag this site.

- [ ] **Step 5: Replace `sign_in_screen.dart` contents**

Full new file contents:

```dart
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_reference/core/auth/logto/auth_controller.dart';
import 'package:flutter_reference/core/auth/logto/auth_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@RoutePage()
class SignInScreen extends ConsumerWidget {
  const SignInScreen({super.key, this.onSuccess});

  final void Function(bool value)? onSuccess;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authControllerProvider, (prev, next) {
      if ((prev?.value, next.value) case (SignedOut() || null, SignedIn())) onSuccess?.call(true);
    });

    final state = ref.watch(authControllerProvider);

    return Scaffold(
      body: state.isLoading
          ? const SizedBox()
          : Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton(
                    onPressed: () => ref.read(authControllerProvider.notifier).signIn(),
                    child: const Text('Sign in with Logto'),
                  ),
                  if (state.hasError)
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

The button now triggers `authController.signIn()` directly. The listener fires `onSuccess` when state transitions to `SignedIn`. No separate sign-in controller, no `currentUserProvider` read, no nullable check.

- [ ] **Step 6: Delete `sign_in_controller.dart`**

Run: `rm lib/core/auth/logto/sign_in_controller.dart`

- [ ] **Step 7: Delete `current_user_provider.dart`**

Run: `rm lib/core/auth/logto/current_user_provider.dart`

- [ ] **Step 8: Run the analyzer**

Run: `flutter analyze`

Expected: no issues. Common things to look for if it fails:
- Stale imports of `sign_in_controller.dart` or `current_user_provider.dart` anywhere — should be none after Tasks 1–7 modifications. The sweep confirmed nothing else imports these.
- `auth_token_interceptor.dart` should be untouched and still work — it only uses `authController.evict()` (still exists) and `authRepository.isSignedIn()` (untouched).
- `example_list_screen.dart` should still work — uses `authController.signOut()` (still exists).
- The exhaustiveness warning on the guard switch should not appear — both `SignedIn` and `SignedOut` are matched.

- [ ] **Step 9: Manual smoke test**

The user runs Flutter; Claude does not. Surface this checklist for the user to walk through:

1. Cold-start signed out → lands on sign-in screen. (`AuthGuard` resolves to `SignedOut`, redirects.)
2. Tap "Sign in with Logto" → browser opens → complete sign-in → app routes to the originally-requested route. (`signIn()` resolves to `SignedIn(user)`, listener calls `onSuccess(true)`, resolver completes.)
3. Cancel the browser sign-in → returned to the sign-in screen with the error text visible. (`signIn()` either throws via SDK or hits the `StateError` branch; state becomes `AsyncError`; `state.hasError` renders the failure line.)
4. Sign out from the example list → returned to the sign-in screen. (`signOut()` sets `AsyncData(SignedOut())`; listenable fires; guard re-evaluates and redirects.)
5. Force a 401 (e.g. expire the access token server-side and hit a guarded endpoint) → eviction → redirected to sign-in. (`AuthTokenInterceptor` calls `evict()`; same listenable path as sign-out.)
6. Cold-start signed in → lands on the protected route directly. (`AuthGuard` resolves to `SignedIn`, calls `resolver.next()`.)

- [ ] **Step 10: Suggested commit**

```
refactor(auth): collapse auth providers into sealed AuthState

Merges authController (AsyncNotifier<bool>), currentUserProvider, and
signInController into a single authControllerProvider of type
AsyncNotifier<AuthState> where AuthState is a sealed SignedIn(user) |
SignedOut() union. Eliminates a race between authController and
currentUserProvider on sign-in success, removes redundant SDK calls,
defends against Logto's silent-success failure mode by re-checking
currentUser() before declaring success, and stops conflating loading,
error, and signed-out states into a single null.
```

---

## Task 2: Update `template-foundations.md`

**Files:**
- Modify: `docs/template-foundations.md` (the "Auth (Logto variant)" section, around lines 492–552)

- [ ] **Step 1: Update the layout block**

In `docs/template-foundations.md`, find the layout block under "**Layout:**" in the "Auth (Logto variant)" section. Replace its contents to read:

```
lib/core/auth/logto/
  auth_user.dart                 # freezed AuthUser (OIDC claims-derived)
  auth_state.dart                # sealed AuthState — SignedIn(user) | SignedOut
  auth_repository.dart           # global authRepository, wraps LogtoClient
  auth_controller.dart           # AsyncNotifier<AuthState> + provider — durable session state and sign-in/out actions
  auth_change_listenable.dart    # ReevaluateListenable bridging Riverpod → auto_route
  auth_guard.dart                # AutoRouteGuard subclass
  auth_token_interceptor.dart    # Dio interceptor (attach + 401 handling)
  screens/
    sign_in_screen.dart          # @RoutePage() — Logto button + browser flow
```

(Removed: `sign_in_controller.dart`, `current_user_provider.dart`. Added: `auth_state.dart`.)

- [ ] **Step 2: Update the "Architecture" bullets**

Find the bullet list starting at "**`AuthRepository` is a top-level global**". Replace the four bullets that currently cover `AuthController`, `SignInController`, `currentUserProvider`, and `AuthChangeListenable` with:

```markdown
- **`AuthState` is a sealed union** — `SignedIn(AuthUser user) | SignedOut()`. Plain Dart sealed class (no freezed) because consumers always pattern-match or `is`-check; structural equality isn't required. Keeps loading/error (carried by `AsyncValue` itself) cleanly separate from "definitely signed out".
- **`AuthController extends AsyncNotifier<AuthState>`** — single durable source of truth for the session, keep-alive. Owns `signIn()` and `signOut()` directly, so consumers never have to coordinate two providers. `signIn()` re-checks `authRepository.currentUser()` after the SDK call to defend against the Logto SDK's silent-success failure mode (`signIn` returns normally without actually authenticating); a null result becomes a `StateError` that the UI renders via `state.hasError`.
- **`AuthChangeListenable`** (subclass of auto_route's `ReevaluateListenable`) bridges `authControllerProvider` to the router. Filters to **confirmed `SignedIn` ↔ `SignedOut` transitions only** (skips loading edges and errors) — that filter is what keeps the listenable from chattering during normal operation.
```

(Removed: separate `SignInController` bullet and separate `currentUserProvider` bullet — both folded into the new `AuthController`. Added: `AuthState` bullet at the top.)

- [ ] **Step 3: Update the `AuthGuard` bullet**

Find the bullet beginning "**`AuthGuard.onNavigation`** awaits `authControllerProvider.future`". Replace it with:

```markdown
- **`AuthGuard.onNavigation`** awaits `authControllerProvider.future` (with `.catchError((_) => const SignedOut())` for safety) on the initial nav and pattern-matches on the resolved `AuthState` — `SignedIn` calls `resolver.next()`, `SignedOut` calls `resolver.redirectUntil(SignInRoute(onSuccess: ...))`. Cold-start gets a guard-driven decision; later state changes get listenable-driven re-evaluation. Two mechanisms that don't overlap.
```

- [ ] **Step 4: Update the state-vs-routing decision split table**

Find the table with header `| Mechanism | Drives |`. Update its rows to:

```markdown
| Mechanism | Drives |
|---|---|
| Guard's `await future` | Initial cold-start nav decision (does the user land on `ExampleListRoute` or `SignInRoute`?). |
| `AuthChangeListenable` → `reevaluateGuards()` | Sign-out, 401 eviction. Both flip auth state from `SignedIn` to `SignedOut`; the listener fires guards on the existing stack and the user is redirected. |
| `SignInRoute(onSuccess: ...)` callback | Sign-in success. The screen listens to `authControllerProvider` and fires `onSuccess` on the first `SignedIn` value; the resolver completes the original held navigation. No reliance on the listenable for this path. |
```

- [ ] **Step 5: Update the "Why this isn't redundant" paragraph**

Find the paragraph beginning "**Why this isn't redundant.**". Replace it with:

```markdown
**Why this isn't redundant.** Sign-in success (`SignedOut → SignedIn`) is handled by the explicit callback — `AuthChangeListenable`'s filter passes that transition through to `notifyListeners`, but it's a no-op because the guard would just see `SignedIn` and approve, which is what the resolver was already doing. Sign-out / eviction (`SignedIn → SignedOut`) requires the listener because there's no held resolver in those flows — the user is already on a protected route.
```

- [ ] **Step 6: Update the sign-in screen UX detail paragraph**

Find the paragraph beginning "**Sign-in screen UX detail.**". The current text describes a now-removed `isSigningIn` local bool. Replace with:

```markdown
**Sign-in screen UX detail.** While `authControllerProvider` is in `AsyncLoading` (browser open → close → resolver completion), the screen renders an empty `SizedBox` instead of the button. That covers the entire sign-in transition without a flash of the sign-in button between browser-close and route-change. On error, `state.hasError` renders the failure line beneath the button.
```

- [ ] **Step 7: Suggested commit**

```
docs(template-foundations): reflect collapsed auth providers

Updates the Auth (Logto variant) section to describe the single
AsyncNotifier<AuthState> shape (sealed SignedIn | SignedOut union) and
removes references to the now-deleted sign_in_controller and
current_user_provider.
```

---

## Task 3: Update `pending.md`

**Files:**
- Modify: `docs/pending.md`

`pending.md` doesn't have an existing entry for this consolidation, so the only update is documenting that the cleanup happened so future-you knows the auth section in `template-foundations.md` reflects post-collapse shape. Keeps the file honest without inventing a backlog item we never had.

- [ ] **Step 1: Note the change in `pending.md`**

In `docs/pending.md`, the file currently has an empty "In progress" section:

```markdown
## In progress

_(none yet — add items here when actively working on them)_
```

Leave this section as-is — by the time this plan is executed and committed, the work is done. Nothing belongs in "In progress".

The "## Auth — additional variants" section (around line 22) describes Firebase + custom JWT variants with "Different `signIn` signature than Logto." That description still applies — the collapsed Logto controller defines the surface area future variants will need to match (`AsyncNotifier<AuthState>` with `signIn()`/`signOut()`/`evict()`). No edit needed there.

If anything *was* added to `pending.md` while iterating on this plan, remove it now. Otherwise this task is a no-op.

- [ ] **Step 2: Suggested commit**

If no edit was needed, skip this step. Otherwise:

```
docs(pending): clean up after auth provider collapse
```

---

## Verification before considering this plan complete

- `flutter analyze` is clean.
- The six manual smoke-test scenarios in Task 1 Step 9 all pass.
- `docs/template-foundations.md` "Auth (Logto variant)" section reads consistently — no stale `bool`, `SignInController`, or `currentUserProvider` mentions.
- `git grep -nE 'sign_in_controller|signInControllerProvider|current_user_provider|currentUserProvider'` returns no matches in `lib/`. (It may still match `docs/superpowers/plans/2026-05-08-logto-auth.md` — that's the original plan, leave it.)