import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_reference/core/database/app_database.dart';
import 'package:flutter_reference/features/example/data/models/example_dto.dart';

class ExampleRepository {
  ExampleRepository(this._db, this._dio);

  final AppDatabase _db;
  final Dio _dio;

  Stream<List<ExampleDto>> watchAll() {
    return _db.select(_db.example).watch().map(
      (rows) => rows.map((r) => r.toDto()).toList(),
    );
  }

  Future<ExampleDto?> getById(int id) async {
    final row = await (_db.select(_db.example)..where((t) => t.id.equals(id))).getSingleOrNull();
    return row?.toDto();
  }

  Future<int> create({required String name}) {
    return _db.into(_db.example).insert(ExampleCompanion.insert(name: name));
  }

  Future<int> updateName(int id, String name) {
    return (_db.update(_db.example)..where((t) => t.id.equals(id))).write(ExampleCompanion(name: Value(name)));
  }

  Future<int> deleteById(int id) {
    return (_db.delete(_db.example)..where((t) => t.id.equals(id))).go();
  }

  Future<void> refreshAll() async {
    final response = await _dio.get<List<dynamic>>('/examples');
    final dtos = (response.data ?? const []).map((j) => ExampleDto.fromJson(j as Map<String, dynamic>)).toList();

    await _db.batch((b) {
      b.deleteAll(_db.example);
      b.insertAll(_db.example, dtos.map((d) => d.toCompanion()).toList());
    });
  }
}
