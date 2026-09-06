# flutter_reference

The development app behind the [`based_flutter`](https://github.com/callumw-k/based_flutter) Mason brick. Every foundation the brick ships is built and tested here first, in a Flutter app you can actually run, then synced across.

**This is not the repo you clone to start a project.** Nothing here is templated. To create a project, use the brick.

## Creating a project

Install [`mason_cli`](https://pub.dev/packages/mason_cli) and [`fvm`](https://fvm.app), then:

```bash
mason add -g based_flutter \
  --git-url https://github.com/callumw-k/based_flutter \
  --git-ref v0.3.0

mason make based_flutter
```

Mason prompts for the project name, display name, description, organisation and Logto redirect scheme. The post-gen hook pins the Flutter SDK, scaffolds the platform directories, patches the Android and iOS configuration for OAuth, runs codegen and makes an initial commit.

The full guide, including the variable reference and troubleshooting, is in the [brick's README](https://github.com/callumw-k/based_flutter#readme).

## What's in here

Riverpod 3 with hand-written providers, Drift, Dio, Logto auth, Talker logging, auto_route and freezed. The architecture is documented in [`docs/template-foundations.md`](docs/template-foundations.md), which ships into generated projects as their own reference.

## Running this app

The SDK is pinned in `.fvmrc`, so run everything through fvm:

```bash
fvm install
cp env/example.json env/dev.json
$EDITOR env/dev.json          # API base URL and Logto credentials
fvm flutter run --dart-define-from-file=env/dev.json
```

`fvm flutter analyze` and `fvm flutter test` should both come back clean. If they do not, the brick will carry the breakage into every project generated from it.

## Changing a foundation

Make the change here, run the app, then sync it into the brick:

```bash
cd ../based_flutter
dart run tool/sync.dart
```

The sync script copies everything from here into the brick's `__brick__/` tree except an exclusion list, rewriting `flutter_reference` tokens into mason variables as it goes. It skips this README, `CLAUDE.md`, `docs/pending.md`, `env/`, generated code and the platform directories, which `flutter create` and `build_runner` rebuild in the generated project. See the brick's README for the full list.
