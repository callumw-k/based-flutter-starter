import 'package:flutter_reference/core/database/app_database_provider.dart';
import 'package:flutter_reference/core/network/dio_provider.dart';
import 'package:flutter_reference/features/example/data/example_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'example_repository_provider.g.dart';

@Riverpod(keepAlive: true)
ExampleRepository exampleRepository(Ref ref) {
  return ExampleRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(dioProvider),
  );
}