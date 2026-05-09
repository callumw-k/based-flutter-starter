# Mason Brick Conversion Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Convert `flutter_reference/` into a Mason brick distributed as `based_flutter/`, including a sync workflow for ongoing updates from the source repo.

**Architecture:** based_flutter is a standard Mason brick with `brick.yaml`, a `__brick__/{{project_name.snakeCase()}}/` template tree, a `hooks/post_gen.dart` for post-generation automation, and a maintainer-only `tool/sync.dart` that copies + token-substitutes files from a configured `flutter_reference/` checkout into the brick output path. Manual sync — flutter_reference remains the working source of truth. Five brick variables (`project_name`, `app_name`, `description`, `org_name`, `auth_redirect_scheme`); no auth/drift opt-out variants in v1.

**Tech Stack:** Mason (brick framework), Dart (sync script + hooks), Flutter (brick output target).

**User-runs-commands rule:** the engineer running this plan must NOT execute `flutter`, `dart pub get`, `dart run`, `mason`, or `git commit` commands. Surface each command as text and ask the user to run it. The engineer creates and edits files, surfaces verification commands, and waits for the user before proceeding.

**Spec reference:** `docs/superpowers/specs/2026-05-09-mason-brick-conversion-design.md`

---

## File Structure

**flutter_reference/ (source repo, edited in Phase A only):**

| Path | Action | Responsibility |
|---|---|---|
| `docs/template-foundations.md` | Modify | Strip brick-self-referential preamble + maintainer-only sections; keep "Decided foundations" + "Layout reference". |
| `docs/template-purpose.md` | Create | Brick purpose + maintainer instructions (extracted from template-foundations.md). |
| `docs/pending.md` | No change | Already covers items previously listed under "Open questions / future iterations". |

**based_flutter/ (new repo at `~/Documents/projects/active/based_flutter/`):**

| Path | Responsibility |
|---|---|
| `.gitignore` | Ignore `.dart_tool/`, `pubspec.lock`, `.idea/`, `.vscode/` (workspace-level only). |
| `README.md` | Maintainer-facing: brick purpose, sync workflow, how to release. |
| `brick.yaml` | Mason brick metadata + variable declarations. |
| `pubspec.yaml` | Dart package metadata for `tool/sync.dart` dependencies (`args`, `glob`, `path`). |
| `tool/sync.dart` | Maintainer-only: rsync flutter_reference → `__brick__/`, apply substitutions. |
| `hooks/pubspec.yaml` | Hook deps (`mason: any`). |
| `hooks/post_gen.dart` | Runs `flutter create`, manifest patch, `flutter pub get`, `build_runner`, `git init`. |
| `__brick__/{{project_name.snakeCase()}}/README.md` | Consumer-facing: post-gen steps, env vars, Logto admin. Hand-authored. |
| `__brick__/{{project_name.snakeCase()}}/env/example.json` | Placeholder env values. Hand-authored. |
| `__brick__/{{project_name.snakeCase()}}/lib/**` | Synced from `flutter_reference/lib/` with substitutions. |
| `__brick__/{{project_name.snakeCase()}}/pubspec.yaml` | Synced + substituted (`name`, `description`). |
| `__brick__/{{project_name.snakeCase()}}/analysis_options.yaml` | Synced as-is. |
| `__brick__/{{project_name.snakeCase()}}/.gitignore` | Synced as-is. |
| `__brick__/{{project_name.snakeCase()}}/.metadata` | Synced as-is. |
| `__brick__/{{project_name.snakeCase()}}/docs/template-foundations.md` | Synced + substituted. |

---

## Phase A — flutter_reference docs restructure

Goal: produce a `template-foundations.md` that ships cleanly to brick consumers, and move brick-meta content into `template-purpose.md`.

### Task A1: Create `docs/template-purpose.md`

**Files:**
- Create: `/home/callum/Documents/projects/active/flutter_reference/docs/template-purpose.md`

- [ ] **Step 1: Create the file with the maintainer-only content**

```markdown
# Template Purpose & Maintenance Notes

This document holds brick-internal context that does **not** ship to consumers of the `based_flutter` Mason brick. It pairs with `template-foundations.md` (decided foundations — consumer-shippable) and `pending.md` (active backlog).

---

## Purpose

This repo is the seed for a Mason brick — a reusable, opinionated Flutter project template (`based_flutter`). It is built **iteratively**: foundations are added only when a feature or concrete problem motivates them. Avoid speculative scaffolding.

Anything decided in `template-foundations.md` should be defensible as something we'd want in **every** new Flutter project. App-specific concerns do not belong in the brick.

---

## How to use these documents

When starting work on a new piece of the template:

1. **Read the relevant section of `template-foundations.md`** — it may already lock in a decision.
2. **If extending**, update `template-foundations.md` in the same change that adds the feature.
3. **If a backlog item now needs resolving**, brainstorm it explicitly, then move it from `pending.md` to a "Decided foundations" section in `template-foundations.md` with the rationale.
4. **Append new open questions to `pending.md`** as they emerge. Don't pre-answer questions that aren't blocking current work.

---

## Brick maintenance

The Mason brick lives in the sibling repo `based_flutter/`. Manual sync workflow: after meaningful changes to `flutter_reference/`, run `dart run tool/sync.dart` from the based_flutter checkout. See based_flutter's `README.md` for details.

Files in this repo that are **never** synced into the brick: `docs/template-purpose.md`, `docs/pending.md`, `docs/superpowers/`, `env/*.json`, platform directories (`android/`, `ios/`, etc.).
```

- [ ] **Step 2: Suggest commit (do not run)**

Suggested message:

```
docs: add template-purpose.md for brick-meta content
```

### Task A2: Strip brick-meta content from `docs/template-foundations.md`

**Files:**
- Modify: `/home/callum/Documents/projects/active/flutter_reference/docs/template-foundations.md`

The current file has four sections that are either brick-self-referential or already covered elsewhere. Replace each with the changes below.

- [ ] **Step 1: Replace the Purpose preamble (lines 1-13)**

Find:

```markdown
# Template Foundations

A living reference for the `flutter_reference` Mason brick template. This is a snapshot of decisions made so far, plus open questions to revisit as features are added. Update this document each time a decision is made or a question is resolved.

---

## Purpose

This repo is the seed for a Mason brick — a reusable, opinionated Flutter project template. It is built **iteratively**: foundations are added only when a feature or concrete problem motivates them. Avoid speculative scaffolding.

Anything decided here should be defensible as something we'd want in **every** new Flutter project. App-specific concerns do not belong in the brick.

---
```

Replace with:

```markdown
# Template Foundations

Architectural reference for this project's foundations: the choices made and why. Each section captures one concern (state management, networking, error model, theming, etc.) and the rationale behind it.

---
```

- [ ] **Step 2: Reframe the "Proposed but not yet decided" section as "Layout reference"**

Find (around line 586):

```markdown
## Proposed but not yet decided

These were sketched but deferred until a feature actually motivates them. Revisit when relevant.

### Current `core/` layout (for reference)

The actual layout, reflecting what's been built:
```

Replace with:

```markdown
## Layout reference

The actual layout of `lib/core/`, reflecting what's been built:
```

(Leave the code block and the trailing paragraph "Each sub-folder is documented…" untouched.)

- [ ] **Step 3: Delete the "Open questions / future iterations" section**

Find (around line 619-633):

```markdown
---

## Open questions / future iterations

Items to revisit when the relevant feature work begins. Not exhaustive — append as new questions surface.

- **Flavours** — `main_dev.dart` / `main_staging.dart` / `main_prod.dart` + native build configuration. Add when a real environment-specific config motivates it.
- **Linting** — `analysis_options.yaml` baseline (`flutter_lints` vs `very_good_analysis` vs custom). Custom lint packages (e.g. `custom_lint`, `riverpod_lint`). Worth deciding before brick conversion — lint changes after the brick ships are painful for consumers.
- **Localisation** — `flutter_localizations` + `intl` vs. `slang`. Folder placement of `.arb` / locale files.
- **Persistence beyond Drift** — `shared_preferences` provider scaffolding (auth's `flutter_secure_storage` need is already met internally by `logto_dart_sdk`).
- **Additional auth variants** — Firebase variant (in-app credentials, ID tokens) and custom JWT variant (own-backend) as parallel folders to `lib/core/auth/logto/`.
- **Mason brick variables** — which decisions become user-facing brick variables (`auth_provider: logto | firebase`, `app_name`, `package_id`, `org_id`, seed colour, `use_drift: y/n`, etc.) vs. always-on defaults.
- **Mason hooks** — `pre_gen` / `post_gen` for tasks like running `flutter pub get`, initial codegen, manifest scheme replacement for the auth redirect URI.
- **Tests** — testing approach for repositories, notifiers, widgets, and golden tests. To be discussed before any test scaffolding is added (per user preference: ask before including tests in plans).
- **CI** — lint/test/build pipeline. Out of scope until one is needed.
```

Delete the entire block (and the leading `---` separator). Items already exist in `pending.md`.

- [ ] **Step 4: Delete the "How to use this document" section**

Find (lines 637-644 after prior deletions, will shift):

```markdown
---

## How to use this document

When starting work on a new piece of the template:

1. **Read the relevant section above** — it may already lock in a decision.
2. **If extending**, update this document in the same change that adds the feature.
3. **If a "Proposed but not decided" item now needs resolving**, brainstorm it explicitly, then move it to "Decided foundations" with the rationale.
4. **Append new open questions** as they emerge. Don't pre-answer questions that aren't blocking current work.
```

Delete the entire block. This guidance now lives in `docs/template-purpose.md`.

- [ ] **Step 5: Verify the document still flows**

Open the file and read it from top to bottom. The structure should now be:

```
# Template Foundations
[brief intro]
---
## Decided foundations
[all the existing subsections]
---
## Layout reference
[the core/ tree]
[trailing paragraph]
```

No dangling `---` separators, no "Purpose" header, no "Open questions" header, no "How to use this document" header.

### Task A3: Suggest commit for Phase A

- [ ] **Step 1: Suggest commit (do not run)**

Suggested message:

```
docs: split template-foundations and add template-purpose

Move brick-self-referential preamble + maintainer-only sections out of
template-foundations.md into a new template-purpose.md. Drop the
"Open questions" section (already covered by pending.md) and "How to use
this document" (now in template-purpose). Reframe the lone "Proposed but
not yet decided" subsection as "Layout reference". Result:
template-foundations.md is now consumer-shippable as part of the
based_flutter brick.
```

---

## Phase B — Brick scaffolding

Goal: stand up `~/Documents/projects/active/based_flutter/` as a fresh git repo with all hand-authored files (no synced content yet).

### Task B1: Initialise based_flutter as git repo

- [ ] **Step 1: Verify the directory exists and is empty**

Run: `ls -la /home/callum/Documents/projects/active/based_flutter/`
Expected: empty directory (or `.` and `..` only).

- [ ] **Step 2: Surface git init command for user to run**

Surface to the user:

```
git -C /home/callum/Documents/projects/active/based_flutter init
```

Wait for confirmation.

### Task B2: Create `.gitignore`

**Files:**
- Create: `/home/callum/Documents/projects/active/based_flutter/.gitignore`

- [ ] **Step 1: Write the file**

```gitignore
# Dart / Flutter tooling
.dart_tool/
.packages
pubspec.lock
build/

# IDE
.idea/
.vscode/
*.iml

# OS
.DS_Store
Thumbs.db

# Mason
.mason/
```

Note: `pubspec.lock` is ignored at the based_flutter level (this repo is a tooling repo, not a published library). The `__brick__/{{project_name.snakeCase()}}/` tree has its own `.gitignore` synced from flutter_reference for the consumer's project.

### Task B3: Author maintainer-facing `README.md`

**Files:**
- Create: `/home/callum/Documents/projects/active/based_flutter/README.md`

- [ ] **Step 1: Write the README**

```markdown
# based_flutter

A Mason brick that scaffolds an opinionated Flutter project: Riverpod 3 (hand-written providers), Drift, Dio, Logto auth, Talker logging, auto_route, freezed.

This README is for the brick **maintainer**. The consumer-facing README lives at `__brick__/{{project_name.snakeCase()}}/README.md` and ships into generated projects.

## Source of truth

Foundations are developed in the sibling repo `flutter_reference/` (a working Flutter app that exercises every brick foundation). After meaningful changes there, manually sync into this brick.

Layout assumption: `flutter_reference/` and `based_flutter/` live as siblings under the same parent (e.g. `~/Documents/projects/active/`). Override with `--source` if your layout differs.

## Sync workflow

```bash
# Default: auto-detect ../flutter_reference
dart run tool/sync.dart

# Explicit source path
dart run tool/sync.dart --source ../path/to/flutter_reference

# Dry run (no writes)
dart run tool/sync.dart --dry-run
```

The script:

1. Verifies the source's `pubspec.yaml` declares `name: flutter_reference`.
2. Wipes `__brick__/{{project_name.snakeCase()}}/lib/` and `__brick__/{{project_name.snakeCase()}}/docs/template-foundations.md` so deletions in source propagate.
3. Copies allowed files from source into the brick, applying token substitutions (see `tool/sync.dart` for the rule list).
4. Prints a summary plus `git status --short`.

The script never auto-commits — review the diff in this repo, then commit manually.

## Hand-authored brick files

These are **not** touched by sync (edit them in this repo):

- `__brick__/{{project_name.snakeCase()}}/README.md` — consumer-facing post-gen guide.
- `__brick__/{{project_name.snakeCase()}}/env/example.json` — placeholder env values.

## Brick variables

| Variable | Default | Purpose |
|---|---|---|
| `project_name` | `my_app` | Snake-case Dart package name + lib/ directory + import paths. |
| `app_name` | `My App` | MaterialApp title, Android `android:label`, iOS `CFBundleDisplayName`. |
| `description` | `A new Flutter project.` | pubspec description. |
| `org_name` | `com.example` | Reverse-domain prefix, composed with project_name for bundle ids. |
| `auth_redirect_scheme` | `io.logto` | Logto OAuth redirect scheme (Env defaults + AndroidManifest intent-filter). |

## Local install

```bash
mason add based_flutter --path /home/callum/Documents/projects/active/based_flutter
mason make based_flutter
```

## Excluded from sync

The sync script never copies these from `flutter_reference/`:

- `pubspec.lock`, `.dart_tool/`, `build/`
- `**/*.g.dart`, `**/*.freezed.dart` (regenerated by build_runner)
- `android/`, `ios/`, `web/`, `linux/`, `macos/`, `windows/` (generated by `flutter create .` in post_gen)
- `env/` (real auth values risk)
- `docs/pending.md`, `docs/template-purpose.md`, `docs/superpowers/`
- `.git/`, `.idea/`, `.vscode/`
```

### Task B4: Author `brick.yaml`

**Files:**
- Create: `/home/callum/Documents/projects/active/based_flutter/brick.yaml`

- [ ] **Step 1: Write the file**

```yaml
name: based_flutter
description: An opinionated Flutter starter with Riverpod 3, Drift, Dio, Logto auth, and Talker logging.
version: 0.1.0
environment:
  mason: ">=0.1.0-dev <0.2.0"

vars:
  project_name:
    type: string
    description: Snake-case project name (Dart package name and lib/ directory).
    default: my_app
    prompt: Project name?
  app_name:
    type: string
    description: Display name (MaterialApp title, Android android:label, iOS CFBundleDisplayName).
    default: My App
    prompt: App display name?
  description:
    type: string
    description: pubspec description.
    default: A new Flutter project.
    prompt: Project description?
  org_name:
    type: string
    description: Reverse-domain organisation prefix; composes with project_name for bundle ids.
    default: com.example
    prompt: Organisation (reverse-domain)?
  auth_redirect_scheme:
    type: string
    description: URI scheme for the Logto OAuth redirect (must match Logto admin allowlist).
    default: io.logto
    prompt: Auth redirect scheme?
```

### Task B5: Author consumer-facing `__brick__/{{project_name.snakeCase()}}/README.md`

**Files:**
- Create: `/home/callum/Documents/projects/active/based_flutter/__brick__/{{project_name.snakeCase()}}/README.md`

- [ ] **Step 1: Write the file**

(Note: the literal `{{` and `}}` braces below are Mason variable placeholders; the file path itself contains literal `{{project_name.snakeCase()}}` as a directory name on disk.)

```markdown
# {{app_name}}

{{description}}

## Generated by based_flutter

This project was scaffolded from the [based_flutter](https://github.com/callum/based_flutter) Mason brick. The architecture is documented in `docs/template-foundations.md`.

## Post-generation steps

The post-gen hook has already run `flutter create .`, applied an AndroidManifest patch for the Logto OAuth redirect, fetched dependencies, run `build_runner`, and made an initial git commit.

To finish setup:

### 1. Configure environment

The app expects compile-time env values for the API and Logto credentials. Copy the example and fill in real values:

```bash
cp env/example.json env/dev.json
$EDITOR env/dev.json
```

Required keys:

- `API_BASE_URL` — your backend.
- `LOGTO_ENDPOINT` — your Logto tenant URL.
- `LOGTO_APP_ID` — Logto application id.
- `AUTH_REDIRECT_URI` — must match the scheme in `AndroidManifest.xml` and the Logto admin redirect URI (default: `{{auth_redirect_scheme}}://callback`).
- `AUTH_POST_SIGN_OUT_URI` — post sign-out target (default: `{{auth_redirect_scheme}}://home`).
- `API_RESOURCE` — Logto API resource identifier.

### 2. Configure Logto admin

In your Logto admin console:

- **Native apps → your app → Redirect URIs:** add `{{auth_redirect_scheme}}://callback`.
- **Native apps → your app → Post sign-out redirect URIs:** add `{{auth_redirect_scheme}}://home`.
- **API resources:** register a resource with the value you set as `API_RESOURCE` above.

### 3. Run the app

```bash
flutter run --dart-define-from-file=env/dev.json
```

The first screen is the sign-in screen. After a successful sign-in, you land on the example feature.

## Project layout

See `docs/template-foundations.md` for the full architectural reference. Short version:

```
lib/
  core/           # Shared infrastructure (network, database, auth, theme, logging, errors, router)
  features/
    example/     # Demo feature: drift table + repo + freezed DTO + sync/list notifiers
  bootstrap.dart  # Error handlers + ProviderScope
  app.dart        # MaterialApp.router root
  main.dart       # One-line entry
docs/
  template-foundations.md  # Architectural reference
env/
  example.json    # Placeholder env values (copy to dev.json / prod.json)
```

## Removing the example feature

The `lib/features/example/` directory is scaffolding meant to demonstrate patterns. To remove it:

1. Delete `lib/features/example/`.
2. In `lib/core/database/app_database.dart`, remove `Example` from the `tables` list.
3. In `lib/core/router/app_router.dart`, remove `ExampleListRoute` from `routes` and replace `SignInRoute(onSuccess: ...)` to point at your real authenticated home screen.
4. Re-run `dart run build_runner build --delete-conflicting-outputs`.

## Codegen

After touching `freezed`, `json_serializable`, `drift_dev`, or `auto_route`-annotated files:

```bash
dart run build_runner build --delete-conflicting-outputs
```
```

### Task B6: Author `__brick__/{{project_name.snakeCase()}}/env/example.json`

**Files:**
- Create: `/home/callum/Documents/projects/active/based_flutter/__brick__/{{project_name.snakeCase()}}/env/example.json`

- [ ] **Step 1: Write the file**

```json
{
  "API_BASE_URL": "https://api.example.com",
  "LOGTO_ENDPOINT": "https://your-logto-endpoint.com",
  "LOGTO_APP_ID": "your-logto-app-id",
  "AUTH_REDIRECT_URI": "{{auth_redirect_scheme}}://callback",
  "AUTH_POST_SIGN_OUT_URI": "{{auth_redirect_scheme}}://home",
  "API_RESOURCE": "https://api.example.com"
}
```

### Task B7: Suggest commit for Phase B

- [ ] **Step 1: Suggest commit (do not run)**

Surface to the user:

```
cd /home/callum/Documents/projects/active/based_flutter
git add .gitignore README.md brick.yaml '__brick__/{{project_name.snakeCase()}}/'
```

Suggested message:

```
chore: scaffold based_flutter brick

Add brick.yaml with five variables (project_name, app_name, description,
org_name, auth_redirect_scheme), maintainer README documenting the sync
workflow, and hand-authored consumer files (consumer README + env/example.json).
No synced content yet; sync script and hooks come next.
```

---

## Phase C — Sync script

Goal: implement `tool/sync.dart` so it can populate `__brick__/{{project_name.snakeCase()}}/` from `flutter_reference/`.

### Task C1: Create `pubspec.yaml` for the sync script

**Files:**
- Create: `/home/callum/Documents/projects/active/based_flutter/pubspec.yaml`

- [ ] **Step 1: Write the file**

```yaml
name: based_flutter_tools
description: Maintainer tooling for the based_flutter Mason brick.
publish_to: none
version: 0.1.0

environment:
  sdk: ">=3.0.0 <4.0.0"

dependencies:
  args: ^2.5.0
  glob: ^2.1.2
  path: ^1.9.0
```

- [ ] **Step 2: Surface pub get command for user to run**

Surface to the user:

```
cd /home/callum/Documents/projects/active/based_flutter
dart pub get
```

Wait for confirmation that it succeeded before proceeding.

### Task C2: Implement `tool/sync.dart`

**Files:**
- Create: `/home/callum/Documents/projects/active/based_flutter/tool/sync.dart`

- [ ] **Step 1: Write the file**

```dart
// Maintainer-only tool. Syncs files from a flutter_reference checkout into
// the brick's __brick__ tree, applying per-file token substitutions.

import 'dart:io';

import 'package:args/args.dart';
import 'package:path/path.dart' as p;

const _brickRoot = '__brick__/{{project_name.snakeCase()}}';

// Path prefixes (relative to source root) that are never copied.
const _excludePrefixes = <String>[
  'pubspec.lock',
  '.dart_tool/',
  'build/',
  'android/',
  'ios/',
  'web/',
  'linux/',
  'macos/',
  'windows/',
  'env/',
  'docs/pending.md',
  'docs/template-purpose.md',
  'docs/superpowers/',
  '.git/',
  '.idea/',
  '.vscode/',
];

// File-extension excludes (regenerated by build_runner).
const _excludeSuffixes = <String>[
  '.g.dart',
  '.freezed.dart',
];

class _Rule {
  _Rule(this.match, this.replacements);

  // Predicate over relative path (POSIX-style).
  final bool Function(String relPath) match;
  final List<(String from, String to)> replacements;
}

bool Function(String) _isExactMatch(String exact) =>
    (String path) => path == exact;

bool _isUnderLibAndDart(String path) =>
    path.startsWith('lib/') && path.endsWith('.dart');

final List<_Rule> _rules = [
  _Rule(
    _isExactMatch('pubspec.yaml'),
    const [
      ('name: flutter_reference', 'name: {{project_name.snakeCase()}}'),
      ('description: "A new Flutter project."', 'description: {{description}}'),
    ],
  ),
  _Rule(
    _isUnderLibAndDart,
    const [
      ('package:flutter_reference/', 'package:{{project_name.snakeCase()}}/'),
    ],
  ),
  _Rule(
    _isExactMatch('lib/app.dart'),
    const [
      ("title: 'App',", "title: '{{app_name}}',"),
    ],
  ),
  _Rule(
    _isExactMatch('lib/core/env/env.dart'),
    const [
      ("'io.logto://callback'", "'{{auth_redirect_scheme}}://callback'"),
      ("'io.logto://home'", "'{{auth_redirect_scheme}}://home'"),
    ],
  ),
  _Rule(
    _isExactMatch('docs/template-foundations.md'),
    const [
      ('package:flutter_reference/', 'package:{{project_name.snakeCase()}}/'),
      ('flutter_reference', '{{project_name.snakeCase()}}'),
    ],
  ),
];

bool _isExcluded(String relPath) {
  for (final prefix in _excludePrefixes) {
    if (relPath == prefix) return true;
    if (prefix.endsWith('/') && relPath.startsWith(prefix)) return true;
  }
  for (final suffix in _excludeSuffixes) {
    if (relPath.endsWith(suffix)) return true;
  }
  return false;
}

Future<void> main(List<String> args) async {
  final parser = ArgParser()
    ..addOption('source', help: 'Path to flutter_reference checkout. Defaults to ../flutter_reference.')
    ..addFlag('dry-run', defaultsTo: false, help: 'Preview without writing.')
    ..addFlag('help', abbr: 'h', defaultsTo: false, negatable: false);

  final argv = parser.parse(args);
  if (argv['help'] as bool) {
    stdout.writeln('Usage: dart run tool/sync.dart [options]\n');
    stdout.writeln(parser.usage);
    return;
  }

  final scriptDir = Directory.current;
  final source = Directory(p.normalize(p.absolute(
    (argv['source'] as String?) ?? p.join(scriptDir.path, '..', 'flutter_reference'),
  )));
  final dryRun = argv['dry-run'] as bool;

  if (!source.existsSync()) {
    stderr.writeln('Source directory not found: ${source.path}');
    exit(1);
  }

  await _verifySource(source);

  final brickOut = Directory(p.join(scriptDir.path, _brickRoot));

  if (!dryRun) {
    await _wipeSyncedSubtrees(brickOut);
  }

  final stats = _Stats();
  await for (final entity in source.list(recursive: true, followLinks: false)) {
    if (entity is! File) continue;
    final relPath = p.relative(entity.path, from: source.path).replaceAll(r'\', '/');
    if (_isExcluded(relPath)) {
      stats.skipped++;
      continue;
    }
    final destPath = p.join(brickOut.path, relPath);
    final content = await entity.readAsString();
    final transformed = _applySubstitutions(relPath, content);

    if (dryRun) {
      stats.copied++;
      continue;
    }

    final destFile = File(destPath);
    await destFile.parent.create(recursive: true);
    await destFile.writeAsString(transformed);
    stats.copied++;
  }

  stdout.writeln('Sync ${dryRun ? '(dry-run) ' : ''}complete: ${stats.copied} files written, ${stats.skipped} skipped.');
  if (!dryRun) {
    stdout.writeln('\nDiff in based_flutter:');
    final res = await Process.run('git', ['status', '--short'], workingDirectory: scriptDir.path);
    stdout.write(res.stdout);
  }
}

Future<void> _verifySource(Directory source) async {
  final pubspec = File(p.join(source.path, 'pubspec.yaml'));
  if (!pubspec.existsSync()) {
    stderr.writeln('Source has no pubspec.yaml: ${source.path}');
    exit(1);
  }
  final content = await pubspec.readAsString();
  if (!content.contains('name: flutter_reference')) {
    stderr.writeln('Source pubspec.yaml does not declare name: flutter_reference (got: ${source.path})');
    exit(1);
  }
}

Future<void> _wipeSyncedSubtrees(Directory brickOut) async {
  final lib = Directory(p.join(brickOut.path, 'lib'));
  if (lib.existsSync()) {
    await lib.delete(recursive: true);
  }
  final foundationsDoc = File(p.join(brickOut.path, 'docs', 'template-foundations.md'));
  if (foundationsDoc.existsSync()) {
    await foundationsDoc.delete();
  }
}

String _applySubstitutions(String relPath, String content) {
  var out = content;
  for (final rule in _rules) {
    if (!rule.match(relPath)) continue;
    for (final (from, to) in rule.replacements) {
      out = out.replaceAll(from, to);
    }
  }
  return out;
}

class _Stats {
  int copied = 0;
  int skipped = 0;
}
```

- [ ] **Step 2: Surface a syntax check command for the user**

Surface to the user:

```
cd /home/callum/Documents/projects/active/based_flutter
dart analyze tool/sync.dart
```

Wait for confirmation that there are zero errors / warnings before proceeding.

### Task C3: Run sync script for the first time

- [ ] **Step 1: Surface dry-run command**

Surface to the user:

```
cd /home/callum/Documents/projects/active/based_flutter
dart run tool/sync.dart --dry-run
```

Expected output: a count like "Sync (dry-run) complete: N files written, M skipped." with no exit code.

- [ ] **Step 2: Surface real run command**

Surface to the user:

```
cd /home/callum/Documents/projects/active/based_flutter
dart run tool/sync.dart
```

Expected output: file count + a `git status --short` showing many `??` (new files) under `__brick__/{{project_name.snakeCase()}}/`.

### Task C4: Inspect the synced output

- [ ] **Step 1: Verify lib/ tree was copied with substitutions**

Read: `/home/callum/Documents/projects/active/based_flutter/__brick__/{{project_name.snakeCase()}}/lib/app.dart`

Expected substitutions visible:
- Line with `package:flutter_reference/` should now read `package:{{project_name.snakeCase()}}/`.
- Line with `title: 'App',` should now read `title: '{{app_name}}',`.

- [ ] **Step 2: Verify env.dart substitutions**

Read: `/home/callum/Documents/projects/active/based_flutter/__brick__/{{project_name.snakeCase()}}/lib/core/env/env.dart`

Expected:
- `'io.logto://callback'` → `'{{auth_redirect_scheme}}://callback'`
- `'io.logto://home'` → `'{{auth_redirect_scheme}}://home'`

- [ ] **Step 3: Verify pubspec.yaml substitutions**

Read: `/home/callum/Documents/projects/active/based_flutter/__brick__/{{project_name.snakeCase()}}/pubspec.yaml`

Expected first lines:
- `name: {{project_name.snakeCase()}}`
- `description: {{description}}`

- [ ] **Step 4: Verify docs/template-foundations.md was synced**

Run: `ls /home/callum/Documents/projects/active/based_flutter/__brick__/{{project_name.snakeCase()}}/docs/`

Expected: only `template-foundations.md` (no `pending.md`, no `template-purpose.md`, no `superpowers/`).

- [ ] **Step 5: Verify hand-authored files are intact**

Read: `/home/callum/Documents/projects/active/based_flutter/__brick__/{{project_name.snakeCase()}}/README.md`

Expected: still the consumer-facing README from Task B5 (NOT replaced by anything from flutter_reference).

Read: `/home/callum/Documents/projects/active/based_flutter/__brick__/{{project_name.snakeCase()}}/env/example.json`

Expected: still the placeholder values from Task B6.

- [ ] **Step 6: Verify no real env values leaked**

Run:

```
rg -n 'vault\.calcode\.dev|fwg9mjjpo868kte928dzn|dev\.calcode' /home/callum/Documents/projects/active/based_flutter/__brick__/
```

Expected: no matches. If any line matches, the exclusion rules are wrong — STOP and revisit `_excludePrefixes`.

### Task C5: Suggest commit for Phase C

- [ ] **Step 1: Suggest commit (do not run)**

Surface to the user:

```
cd /home/callum/Documents/projects/active/based_flutter
git add pubspec.yaml tool/ '__brick__/{{project_name.snakeCase()}}/'
```

Suggested message:

```
feat: add sync script and first synced brick output

tool/sync.dart copies lib/, pubspec.yaml, analysis_options.yaml,
.gitignore, .metadata, and docs/template-foundations.md from a sibling
flutter_reference checkout into __brick__/{{project_name.snakeCase()}}/,
applying token substitutions per the rule table. Hand-authored README
and env/example.json are preserved. Real env values from
flutter_reference/env/ are explicitly excluded.
```

---

## Phase D — Hooks

Goal: implement `hooks/post_gen.dart` so `mason make based_flutter` produces a project ready to compile.

### Task D1: Create `hooks/pubspec.yaml`

**Files:**
- Create: `/home/callum/Documents/projects/active/based_flutter/hooks/pubspec.yaml`

- [ ] **Step 1: Write the file**

```yaml
name: based_flutter_hooks
description: Mason hooks for the based_flutter brick.
publish_to: none
version: 0.1.0

environment:
  sdk: ">=3.0.0 <4.0.0"

dependencies:
  mason: any
```

### Task D2: Implement `hooks/post_gen.dart`

**Files:**
- Create: `/home/callum/Documents/projects/active/based_flutter/hooks/post_gen.dart`

- [ ] **Step 1: Write the file**

```dart
import 'dart:io';

import 'package:mason/mason.dart';

Future<void> run(HookContext context) async {
  final projectName = context.vars['project_name'] as String;
  final orgName = context.vars['org_name'] as String;
  final scheme = context.vars['auth_redirect_scheme'] as String;
  final logger = context.logger;

  // 1. Scaffold platform directories.
  await _runCmd(
    logger,
    'flutter',
    ['create', '.', '--org', orgName, '--project-name', projectName],
    progress: 'Scaffolding platform directories',
  );

  // 2. Patch AndroidManifest.xml: launchMode + Logto intent-filter.
  _patchAndroidManifest(scheme, logger);

  // 3. Bump minSdk to 18 in android/app/build.gradle.
  _patchBuildGradle(logger);

  // 4. Fetch dependencies.
  await _runCmd(logger, 'flutter', ['pub', 'get'], progress: 'Fetching dependencies');

  // 5. Generate code.
  await _runCmd(
    logger,
    'dart',
    ['run', 'build_runner', 'build', '--delete-conflicting-outputs'],
    progress: 'Generating code',
  );

  // 6. Initialise git and make initial commit.
  await _runCmd(logger, 'git', ['init'], progress: 'Initialising git');
  await _runCmd(logger, 'git', ['add', '.']);
  await _runCmd(
    logger,
    'git',
    ['commit', '-m', 'Initial commit from based_flutter brick'],
    progress: 'Creating initial commit',
  );
}

Future<void> _runCmd(
  Logger logger,
  String executable,
  List<String> args, {
  String? progress,
}) async {
  final p = progress != null ? logger.progress(progress) : null;
  final result = await Process.run(executable, args, runInShell: true);
  if (result.exitCode != 0) {
    p?.fail();
    logger.err('$executable ${args.join(' ')} failed (exit ${result.exitCode}):');
    if ((result.stderr as String).isNotEmpty) logger.err(result.stderr.toString());
    if ((result.stdout as String).isNotEmpty) logger.err(result.stdout.toString());
    exit(result.exitCode);
  }
  p?.complete();
}

void _patchAndroidManifest(String scheme, Logger logger) {
  final manifest = File('android/app/src/main/AndroidManifest.xml');
  if (!manifest.existsSync()) {
    logger.err('AndroidManifest.xml not found at ${manifest.path}; aborting.');
    exit(1);
  }

  var content = manifest.readAsStringSync();

  // Add android:launchMode="singleTask" to MainActivity if not already present.
  if (!content.contains('android:launchMode="singleTask"')) {
    content = content.replaceFirst(
      'android:name=".MainActivity"',
      'android:name=".MainActivity"\n            android:launchMode="singleTask"',
    );
  }

  // Insert intent-filter inside the MainActivity block before its closing tag.
  // Anchor: the existing main intent-filter for android.intent.action.MAIN.
  // Insert the new intent-filter immediately after that block.
  const mainIntentClose = '</intent-filter>';
  final mainIdx = content.indexOf('android.intent.action.MAIN');
  if (mainIdx == -1) {
    logger.err('Could not locate android.intent.action.MAIN block in AndroidManifest.xml; aborting.');
    exit(1);
  }
  final closeIdx = content.indexOf(mainIntentClose, mainIdx);
  if (closeIdx == -1) {
    logger.err('Could not locate closing </intent-filter> after MAIN action; aborting.');
    exit(1);
  }

  final insertAt = closeIdx + mainIntentClose.length;
  final intentFilter = '''

            <intent-filter>
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="$scheme" />
            </intent-filter>''';

  // Avoid double-insertion if hook is re-run.
  if (!content.contains('android:scheme="$scheme"')) {
    content = content.substring(0, insertAt) + intentFilter + content.substring(insertAt);
  }

  manifest.writeAsStringSync(content);
}

void _patchBuildGradle(Logger logger) {
  final gradle = File('android/app/build.gradle');
  // Newer Flutter versions use build.gradle.kts; check both.
  final gradleKts = File('android/app/build.gradle.kts');
  final target = gradle.existsSync() ? gradle : (gradleKts.existsSync() ? gradleKts : null);
  if (target == null) {
    logger.err('Neither android/app/build.gradle nor build.gradle.kts found; aborting.');
    exit(1);
  }

  var content = target.readAsStringSync();

  // Replace minSdk values pointing at flutter.minSdkVersion (the default placeholder).
  // Two common forms: `minSdk = flutter.minSdkVersion` (kts) or `minSdkVersion flutter.minSdkVersion` (groovy).
  final patterns = <(String, String)>[
    ('minSdk = flutter.minSdkVersion', 'minSdk = 18'),
    ('minSdkVersion flutter.minSdkVersion', 'minSdkVersion 18'),
  ];

  var changed = false;
  for (final (from, to) in patterns) {
    if (content.contains(from)) {
      content = content.replaceFirst(from, to);
      changed = true;
    }
  }

  if (!changed) {
    logger.warn('Could not find a flutter.minSdkVersion line in ${target.path}; minSdk left as-is. Verify it is >= 18 manually.');
    return;
  }

  target.writeAsStringSync(content);
}
```

- [ ] **Step 2: Surface a hook syntax check**

Surface to the user:

```
cd /home/callum/Documents/projects/active/based_flutter/hooks
dart pub get
dart analyze post_gen.dart
```

Expected: no errors / warnings.

### Task D3: Suggest commit for Phase D

- [ ] **Step 1: Suggest commit (do not run)**

Surface to the user:

```
cd /home/callum/Documents/projects/active/based_flutter
git add hooks/
```

Suggested message:

```
feat: add post_gen hook

Runs in order: flutter create . --org/--project-name (platform dirs),
AndroidManifest patch (launchMode singleTask + Logto intent-filter using
auth_redirect_scheme), build.gradle minSdk bump to 18, flutter pub get,
build_runner build, git init + initial commit. Aborts on any failure.
```

---

## Phase E — End-to-end test

Goal: prove `mason make based_flutter` produces a working project.

### Task E1: Register the brick locally

- [ ] **Step 1: Surface mason add command**

Surface to the user:

```
mason add based_flutter --path /home/callum/Documents/projects/active/based_flutter
```

Expected: "✓ Added based_flutter".

### Task E2: Generate into a scratch directory

- [ ] **Step 1: Create a scratch directory**

Surface to the user:

```
mkdir -p /tmp/based_flutter_test
cd /tmp/based_flutter_test
```

- [ ] **Step 2: Surface mason make command**

Surface to the user:

```
cd /tmp/based_flutter_test
mason make based_flutter --on-conflict overwrite
```

Mason will prompt for the five variables. Suggested answers for testing:
- `Project name?` → `test_app`
- `App display name?` → `Test App`
- `Project description?` → `End-to-end test of based_flutter.`
- `Organisation (reverse-domain)?` → `dev.calcode`
- `Auth redirect scheme?` → `dev.calcode`

Expected: hook runs in order — flutter create, manifest patch logs, flutter pub get, build_runner, git init + commit. Final output ends with no errors.

### Task E3: Verify generated project structure

- [ ] **Step 1: Check directory tree**

Surface to the user:

```
eza -T /tmp/based_flutter_test/test_app -L 2 --git-ignore
```

Expected (subset):
```
test_app
├── README.md
├── analysis_options.yaml
├── android
├── docs
│   └── template-foundations.md
├── env
│   └── example.json
├── ios
├── lib
├── pubspec.yaml
└── ...
```

`android/` and `ios/` exist (created by `flutter create`); env/ has only `example.json`; lib/ is the synced foundation.

- [ ] **Step 2: Verify Mustache substitutions resolved**

Surface to the user:

```
cat /tmp/based_flutter_test/test_app/pubspec.yaml | head -3
```

Expected:
```
name: test_app
description: End-to-end test of based_flutter.
publish_to: 'none'
```

(No literal `{{...}}` placeholders.)

- [ ] **Step 3: Verify AndroidManifest has the intent-filter**

Surface to the user:

```
rg -A 5 'dev\.calcode' /tmp/based_flutter_test/test_app/android/app/src/main/AndroidManifest.xml
```

Expected: a block containing `<data android:scheme="dev.calcode" />` and `android:launchMode="singleTask"`.

- [ ] **Step 4: Verify build.gradle minSdk patched**

Surface to the user:

```
rg 'minSdk' /tmp/based_flutter_test/test_app/android/app/build.gradle*
```

Expected: a line containing `minSdk = 18` or `minSdkVersion 18`.

- [ ] **Step 5: Verify generated code is present**

Surface to the user:

```
ls /tmp/based_flutter_test/test_app/lib/core/database/app_database.g.dart
ls /tmp/based_flutter_test/test_app/lib/core/router/app_router.gr.dart
```

Expected: both files exist (created by build_runner step).

- [ ] **Step 6: Verify initial git commit**

Surface to the user:

```
cd /tmp/based_flutter_test/test_app
git log --oneline
```

Expected: one commit with message "Initial commit from based_flutter brick".

### Task E4: Verify the project compiles and runs (with real Logto creds)

- [ ] **Step 1: Surface a real-Logto run command**

The example values shipped in `env/example.json` aren't real Logto credentials — running with them won't authenticate. The user needs their own dev env JSON. Surface to the user:

```
cp /home/callum/Documents/projects/active/flutter_reference/env/example.json /tmp/based_flutter_test/test_app/env/dev.json
# Confirm the AUTH_REDIRECT_URI value matches the auth_redirect_scheme used at gen time (dev.calcode://callback)
```

Then to launch:

```
cd /tmp/based_flutter_test/test_app
flutter run --dart-define-from-file=env/dev.json
```

Expected: app builds, sign-in screen appears on first launch, sign-in flow opens browser, redirect succeeds, example feature renders.

If sign-in fails: check Logto admin has `dev.calcode://callback` in the redirect URIs allowlist (it likely does since flutter_reference uses the same scheme).

### Task E5: Cleanup

- [ ] **Step 1: Surface cleanup command (only after user confirms test passed)**

Surface to the user:

```
rm -rf /tmp/based_flutter_test
```

Do not run this yourself. Wait for user confirmation that they're done inspecting before suggesting it.

---

## Phase F — Final commits + cleanup

Goal: tidy up `pending.md` to reflect items now covered by the brick.

### Task F1: Update flutter_reference's `pending.md`

**Files:**
- Modify: `/home/callum/Documents/projects/active/flutter_reference/docs/pending.md`

The Mason brick concerns are now (mostly) shipped. Keep items that aren't covered by v1.

- [ ] **Step 1: Edit the "Mason brick concerns" section**

Find:

```markdown
## Mason brick concerns

- [ ] **Brick variable design** — what becomes templated: `project_name` (snakeCase for package name), `org_id`, `app_name`, seed colour, `auth_provider: logto | firebase | jwt`, `use_drift` flag, etc.
- [ ] **`pre_gen` / `post_gen` hooks** — post-generation: `flutter pub get`, initial `dart run build_runner build`, AndroidManifest scheme replacement (the redirect-URI scheme needs to become a brick variable, e.g. `{{bundle_id}}://callback`), optionally `flutter create --platforms=...` for the consumer's target platforms.
- [ ] **Brick README** — what the consumer needs to do post-generation: env vars, build_runner, Logto admin setup (if logto variant), platform manifest review, first run.
```

Replace with:

```markdown
## Mason brick concerns

- v1 brick shipped (no auth/drift variants, five fill-in variables, post_gen hook automating flutter create + manifest patch + pub get + build_runner + git init). Tracked in `based_flutter/`.
- [ ] **Auth opt-out variant** — add `auth_provider: none | logto` to brick; "none" strips `lib/core/auth/`.
- [ ] **Additional auth variants in brick** — Firebase + custom JWT (depend on those landing in flutter_reference first).
- [ ] **Drift opt-out variant** — `use_drift: y/n`.
- [ ] **Brick distribution beyond local --path** — push based_flutter to a git host, document `mason add --git-url ...` flow.
```

- [ ] **Step 2: Suggest commit (do not run)**

Suggested message:

```
docs: trim brick concerns from pending now that v1 is shipped
```

### Task F2: Final based_flutter commit if anything changed during testing

If any of E1-E4 surfaced bugs that required fixes to `tool/sync.dart` or `hooks/post_gen.dart`, those fixes should already have been committed via separate `feat:` or `fix:` commits in based_flutter. No catch-all commit needed.

- [ ] **Step 1: Verify based_flutter has a clean working tree**

Surface to the user:

```
cd /home/callum/Documents/projects/active/based_flutter
git status
```

Expected: `nothing to commit, working tree clean`. If not, review and either commit or stash.

---

## Plan complete

After Phase F is done, v1 of based_flutter is ready. Distribution is local-path only (`mason add --path ...`). Pushing to a git host is a follow-up tracked in flutter_reference's `pending.md`.

Future brick updates: re-run `dart run tool/sync.dart` after meaningful changes to flutter_reference, review the diff, commit.