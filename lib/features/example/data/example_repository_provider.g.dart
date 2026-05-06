// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'example_repository_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(exampleRepository)
final exampleRepositoryProvider = ExampleRepositoryProvider._();

final class ExampleRepositoryProvider
    extends
        $FunctionalProvider<
          ExampleRepository,
          ExampleRepository,
          ExampleRepository
        >
    with $Provider<ExampleRepository> {
  ExampleRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'exampleRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exampleRepositoryHash();

  @$internal
  @override
  $ProviderElement<ExampleRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ExampleRepository create(Ref ref) {
    return exampleRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExampleRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExampleRepository>(value),
    );
  }
}

String _$exampleRepositoryHash() => r'8e7a0441fbd1e24e37ae83816930400c10e6dd35';
