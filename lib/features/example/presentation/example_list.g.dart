// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'example_list.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(exampleList)
final exampleListProvider = ExampleListProvider._();

final class ExampleListProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ExampleDto>>,
          List<ExampleDto>,
          Stream<List<ExampleDto>>
        >
    with $FutureModifier<List<ExampleDto>>, $StreamProvider<List<ExampleDto>> {
  ExampleListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'exampleListProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exampleListHash();

  @$internal
  @override
  $StreamProviderElement<List<ExampleDto>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<ExampleDto>> create(Ref ref) {
    return exampleList(ref);
  }
}

String _$exampleListHash() => r'4473294f03320eac0a266bfbf0984afbe51261b3';
