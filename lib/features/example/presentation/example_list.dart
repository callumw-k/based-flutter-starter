import 'package:flutter_reference/features/example/data/example_repository_provider.dart';
import 'package:flutter_reference/features/example/data/models/example_dto.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'example_list.g.dart';

@riverpod
Stream<List<ExampleDto>> exampleList(Ref ref) {
  return ref.watch(exampleRepositoryProvider).watchAll();
}
