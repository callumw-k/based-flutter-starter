// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'example_sync.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(ExampleSync)
final exampleSyncProvider = ExampleSyncProvider._();

final class ExampleSyncProvider
    extends $AsyncNotifierProvider<ExampleSync, void> {
  ExampleSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'exampleSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exampleSyncHash();

  @$internal
  @override
  ExampleSync create() => ExampleSync();
}

String _$exampleSyncHash() => r'5e1988faaf363b077dbcacf25f29a358433aaae3';

abstract class _$ExampleSync extends $AsyncNotifier<void> {
  FutureOr<void> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
