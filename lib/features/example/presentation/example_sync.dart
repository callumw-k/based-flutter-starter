import 'package:flutter_reference/features/example/data/example_repository_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'example_sync.g.dart';

@Riverpod(keepAlive: true)
class ExampleSync extends _$ExampleSync {
  @override
  Future<void> build() async {
    final repo = ref.watch(exampleRepositoryProvider);
    await repo.refreshAll();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(exampleRepositoryProvider).refreshAll(),
    );
  }
}