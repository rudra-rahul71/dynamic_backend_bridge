import 'query_filter.dart';

abstract class DatabaseRepository {
  /// Upserts a single document map in [collection].
  Future<void> saveMap({
    required String collection,
    required String id,
    required Map<String, dynamic> data,
  });

  /// Upserts multiple document maps in [collection] in a single batch operation.
  Future<void> saveMapBatch({
    required String collection,
    required List<Map<String, dynamic>> items,
  });

  /// Queries documents from [collection] with optional filtering, ordering, and pagination.
  Future<List<Map<String, dynamic>>> fetchMap({
    required String collection,
    List<QueryFilter>? filters,
    String? orderBy,
    bool ascending = true,
    int? limit,
    int? offset,
  });

  /// Watches realtime changes on [collection].
  Stream<List<Map<String, dynamic>>> watchMap({
    required String collection,
    List<QueryFilter>? filters,
    List<String> primaryKey = const ['id'],
  });

  /// Deletes a single document by [id] from [collection].
  Future<void> deleteMap({
    required String collection,
    required String id,
    String primaryKey = 'id',
  });

  /// Deletes multiple documents by [ids] from [collection] in a single batch operation.
  Future<void> deleteMapBatch({
    required String collection,
    required List<String> ids,
    String primaryKey = 'id',
  });
}
